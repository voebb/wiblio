# frozen_string_literal: true

module ::ZlbCommunity
  class ChangeCommunityAssignment
    class Failure < StandardError
    end

    def initialize(guardian)
      @guardian = guardian
    end

    def call(category_id:, topic_id:, post_number: nil, expected_assignee:, assignee:)
      raise Discourse::NotFound unless CommunityAssignments.available?

      categories = CommunityDirectory.new(@guardian).visible_categories(category_id)
      Topic.transaction do
        topics = Topic.listable_topics.where(category_id: categories.map(&:id), deleted_at: nil)
        topic =
          @guardian
            .discoverable_topic_scope(topics)
            .lock("FOR NO KEY UPDATE OF topics")
            .find_by(id: topic_id)
        raise Discourse::NotFound unless topic

        target = post_number ? visible_post(topic, post_number) : topic
        assignment = Assignment.lock.find_by(target: target)
        actor =
          Permissions.with_current_actor(@guardian) do |guardian, permissions|
            root = Category.find_by(id: category_id)
            action = post_number ? "assignments.change_post" : "assignments.change_topic"
            raise Discourse::InvalidAccess unless permissions.allowed?(action, target:, root:)
            guardian
          end
        current = assignment if assignment&.active?
        previous_assignee = assignee_identity(current)
        changed = !same_assignee?(previous_assignee, assignee)
        if changed
          unless same_assignee?(previous_assignee, expected_assignee)
            raise Failure, I18n.t("zlb_community.mcp.assignment_changed")
          end
          apply_assignment(actor, target, current, assignee)
          current = Assignment.active.find_by(target: target)
        end

        {
          category_id: categories.first.id,
          topic_id: topic.id,
          post_number: post_number,
          changed: changed,
          assignee: assignee_identity(current),
          status: SiteSetting.enable_assign_status ? current&.status : nil,
        }
      end
    rescue ActiveRecord::RecordNotUnique
      raise Failure, I18n.t("zlb_community.mcp.assignment_changed")
    rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotSaved
      raise Failure, I18n.t("zlb_community.mcp.assignment_failed")
    end

    private

    def visible_post(topic, post_number)
      @guardian
        .filter_visible_posts(Post.where(deleted_at: nil), topic:)
        .lock("FOR NO KEY UPDATE OF posts")
        .find_by(post_number:) || raise(Discourse::NotFound)
    end

    def assignee_identity(assignment)
      assignee = assignment&.assigned_to
      return unless assignee

      if assignment.assigned_to_user?
        { assignee_type: "user", assignee_label: assignee.username }
      else
        { assignee_type: "group", assignee_label: assignee.name }
      end
    end

    def same_assignee?(first, second)
      return first == second if first.nil? || second.nil?

      first[:assignee_type] == second[:assignee_type] &&
        first[:assignee_label].casecmp?(second[:assignee_label].strip)
    end

    def apply_assignment(guardian, target, current, desired)
      assigner = Assigner.new(target, guardian.user)
      return assigner.unassign if desired.nil?

      key = desired.fetch(:assignee_type) == "user" ? :username : :group_name
      assignee =
        DiscourseAssign::AssigneeResolver.resolve!(guardian, key => desired.fetch(:assignee_label))
      result = assigner.assign(assignee, note: current&.note, status: current&.status)
      raise Failure, Assigner.failure_message(result[:reason], assignee) unless result[:success]
    end
  end
end
