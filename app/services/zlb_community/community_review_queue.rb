# frozen_string_literal: true

module ::ZlbCommunity
  class CommunityReviewQueue
    class Conflict < StandardError
    end

    class ActionUnavailable < StandardError
    end

    class TargetUnavailable < StandardError
    end

    class ClaimUnavailable < StandardError
    end

    QUEUED_POST = "ReviewableQueuedPost"
    FLAGGED_POST = "ReviewableFlaggedPost"
    SUPPORTED_ACTIONS = {
      QUEUED_POST => "approve_post",
      FLAGGED_POST => "ignore_and_do_nothing",
    }.freeze

    def self.moderated_ids(guardian, category_id, action: "review.queue")
      categories = CommunityDirectory.new(guardian).visible_categories(category_id)
      permissions = Permissions.new(guardian)
      categories.filter_map do |category|
        category.id if permissions.allowed?(action, target: category, root: categories.first)
      end
    end

    # The sidebar opens Discourse's category filter, including its native
    # review types. MCP handles a narrower set of queued posts and flags.
    def self.sidebar(guardian, category_id)
      # Global staff have the native queue. This section lists only local assignments.
      return if guardian.moderated_category_ids.empty?
      ids = moderated_ids(guardian, category_id, action: "review.sidebar")
      return if ids.empty?

      sidebar_statuses(guardian, category_id => ids).fetch(category_id)
    end

    def self.preload_sidebar(guardian)
      return if guardian.moderated_category_ids.empty?

      assignments =
        Category
          .secured(guardian)
          .where(id: guardian.moderated_category_ids.to_a)
          .preload(:category_community_group, :community_group, parent_category: :community_group)
          .order(:id)
      permissions = Permissions.new(guardian)
      ids_by_root = {}
      assignments.each do |category|
        root = category.category_community_group ? category : category.parent_category
        next unless permissions.allowed?("review.sidebar", target: category, root:)

        # Match the dashboard's first link when all assigned queues are empty.
        ids = ids_by_root[root.id] ||= []
        category == root ? ids.unshift(category.id) : ids << category.id
      end
      sidebar_statuses(guardian, ids_by_root) if ids_by_root.present?
    end

    def self.sidebar_statuses(guardian, ids_by_root)
      counts =
        Reviewable.with_deleted_content do
          Reviewable
            .list_for(guardian.user, preload: false)
            .where(category_id: ids_by_root.values.flatten)
            .reorder(nil)
            .group(:category_id)
            .count
        end
      can_open = guardian.can_see_review_queue?
      ids_by_root.transform_values do |ids|
        {
          can_open:,
          queues: ids.map { |id| { category_id: id, pending_count: counts.fetch(id, 0) } },
        }
      end
    end
    private_class_method :sidebar_statuses

    def self.pending_for(guardian, category_ids)
      scope =
        Reviewable
          .list_for(guardian.user, preload: false)
          .where(category_id: category_ids)
          .order("reviewables.id DESC")
      matching_topic =
        Topic.unscoped.listable_topics.where(
          "topics.id = reviewables.topic_id AND topics.category_id = reviewables.category_id",
        )
      matching_post =
        Post.with_deleted.where(
          "posts.id = reviewables.target_id AND posts.topic_id = reviewables.topic_id",
        )
      queued =
        scope
          .where(type: QUEUED_POST)
          .where(
            "COALESCE(reviewables.payload ->> 'archetype', ?) = ?",
            Archetype.default,
            Archetype.default,
          )
          .where(
            "reviewables.payload ->> 'topic_id' IS NULL OR reviewables.payload ->> 'topic_id' = reviewables.topic_id::text",
          )
          .where("reviewables.payload ->> 'shared_draft' IS NULL")
      flagged =
        scope
          .where(type: FLAGGED_POST, target_type: "Post")
          .where(matching_topic.arel.exists)
          .where(matching_post.arel.exists)
      queued.where(topic_id: nil).or(queued.where(matching_topic.arel.exists)).or(flagged)
    end

    def initialize(guardian, category_id)
      @guardian = guardian
      @category_id = category_id
      @moderated_ids = self.class.moderated_ids(guardian, category_id)
      raise Discourse::InvalidAccess if @moderated_ids.empty?
    end

    def list(limit:, offset:)
      rows =
        pending.includes(:topic, :target, :target_created_by).offset(offset).limit(limit + 1).to_a
      page = rows.first(limit)
      # Discourse hides manual claims when claiming is disabled. A pre-existing
      # claim must still suppress the same actions as the locked write path.
      claims =
        ReviewableClaimedTopic.where(topic_id: page.filter_map(&:topic_id)).index_by(&:topic_id)
      {
        category_id: @category_id,
        claiming: SiteSetting.reviewable_claiming,
        pending_count: pending.reorder(nil).count,
        reviewables:
          page.map do |reviewable|
            summary(reviewable).merge(
              action_ids: supported_actions(reviewable, claims[reviewable.topic_id], @guardian),
              claim: claim_data(claims[reviewable.topic_id]),
            )
          end,
        next_offset: rows.size > limit ? offset + limit : nil,
      }
    end

    def with_reviewable(reviewable_id, action_id, expected_version:)
      with_pending_reviewable(reviewable_id) do |reviewable, claim, actor, permissions, root|
        raise Conflict if expected_version != reviewable.version
        unless permissions.allowed?("review.decide", target: reviewable, root:) &&
                 supported_actions(reviewable, claim, actor).include?(action_id)
          raise ActionUnavailable
        end

        yield reviewable
        summary(reviewable.reload)
      end
    end

    def set_claim(reviewable_id:, claimed:)
      with_pending_reviewable(reviewable_id) do |reviewable, claim, actor, permissions, root|
        raise ActionUnavailable unless reviewable.topic_id

        topic = Topic.with_deleted.find_by(id: reviewable.topic_id)
        unless permissions.allowed?("review.claim", target: topic, root:)
          raise Discourse::InvalidAccess
        end
        raise ClaimUnavailable if claim && (claim.automatic? || claim.user_id != actor.user.id)

        changed = claim.present? != claimed
        if changed
          if claimed
            claim = ReviewableClaimedTopic.create!(topic:, user: actor.user)
            claim.log_topic_history(:claimed, actor.user)
            claim.publish_change(actor.user, claimed: true)
          else
            claim.release(actor.user)
            claim = nil
          end
        end

        {
          category_id: @category_id,
          reviewable_id: reviewable.id,
          topic_id: topic.id,
          changed: changed,
          claim: claim_data(claim),
        }
      end
    rescue ActiveRecord::RecordNotUnique
      raise Conflict
    rescue ActiveRecord::RecordInvalid => error
      unless error.record.is_a?(ReviewableClaimedTopic) &&
               error.record.errors.of_kind?(:topic, :taken)
        raise
      end
      raise Conflict
    end

    private

    def with_pending_reviewable(reviewable_id)
      Reviewable.transaction do
        candidate = pending.where(id: reviewable_id).pick(:id, :topic_id)
        raise TargetUnavailable unless candidate

        _, topic_id = candidate
        if topic_id
          # A claim applies to all pending items on the topic.
          Reviewable.pending.where(topic_id:).order(:id).lock("FOR NO KEY UPDATE").pluck(:id)
        end
        reviewable =
          pending.lock("FOR NO KEY UPDATE OF reviewables").find_by(
            id: reviewable_id,
            topic_id: topic_id,
          )
        raise TargetUnavailable unless reviewable

        verify_target!(reviewable)
        claim = ReviewableClaimedTopic.lock.find_by(topic_id:) if topic_id
        Permissions.with_current_actor(@guardian) do |actor, permissions|
          root = Category.find_by(id: @category_id)
          yield reviewable, claim, actor, permissions, root
        end
      end
    rescue ActiveRecord::Deadlocked
      raise Conflict
    end

    def claim_data(claim)
      return unless claim
      return if !claim.automatic? && SiteSetting.reviewable_claiming == "disabled"

      {
        user_id: claim.user_id,
        automatic: claim.automatic?,
        mine: claim.user_id == @guardian.user.id,
      }
    end

    def pending
      self.class.pending_for(@guardian, @moderated_ids)
    end

    def verify_target!(reviewable)
      return if reviewable.topic_id.nil?

      # The reviewable lock also serializes category changes made by Discourse.
      # PostCreator takes its own topic mutex when approving a queued reply.
      unless Topic.unscoped.listable_topics.exists?(
               id: reviewable.topic_id,
               category_id: reviewable.category_id,
             )
        raise TargetUnavailable
      end
      return unless reviewable.type == FLAGGED_POST

      post =
        Post
          .with_deleted
          .lock("FOR NO KEY UPDATE")
          .find_by(id: reviewable.target_id, topic_id: reviewable.topic_id)
      raise TargetUnavailable unless post
    end

    def supported_actions(reviewable, claim, actor)
      return [] if claim && claim.user_id != actor.user.id
      return [] if reviewable.topic_id && !claim && SiteSetting.reviewable_claiming == "required"
      action_id = SUPPORTED_ACTIONS.fetch(reviewable.type)
      offered =
        reviewable
          .actions_for(actor)
          .bundles
          .any? do |bundle|
            bundle.actions.any? do |action|
              action.server_action == action_id && !action.dsa_classification_required &&
                !action.require_reject_reason && !action.client_action
            end
          end
      offered ? [action_id] : []
    end

    def summary(reviewable)
      {
        reviewable_id: reviewable.id,
        category_id: reviewable.category_id,
        topic_id: reviewable.topic_id,
        type: reviewable.type,
        status: reviewable.status,
        version: reviewable.version,
        review_path: "/review/#{reviewable.id}",
      }
    end
  end
end
