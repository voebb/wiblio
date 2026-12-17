# frozen_string_literal: true

module ::ZlbCommunity
  class CommunityDirectory
    def self.list(guardian:, limit: 25, after_id: 0)
      new(guardian).list(limit: limit, after_id: after_id)
    end

    def self.details(guardian:, category_id:)
      new(guardian).details(category_id)
    end

    def self.access(guardian:, category_id:, username: nil, post_id: nil)
      new(guardian).access(category_id, username, post_id:)
    end

    def initialize(guardian)
      @guardian = guardian
      @permissions = Permissions.new(guardian)
      raise Discourse::InvalidAccess unless guardian.authenticated?
    end

    def list(limit:, after_id:)
      limit = limit.to_i.clamp(1, 100)
      visible =
        communities
          .where("categories.id > ?", after_id.to_i)
          .find_each(batch_size: 100)
          .lazy
          .select { |category| @permissions.allowed?("community.view", target: category) }
          .first(limit + 1)

      page = visible.first(limit)
      {
        communities: page.map { |category| community_data(category) },
        next_after_id: visible.size > limit ? page.last.id : nil,
      }
    end

    def details(category_id)
      community = find_community(category_id)
      community_data(community).merge(
        subcategories: visible_subcategories(community).map { |category| category_data(category) },
      )
    end

    def access(category_id, username, post_id: nil)
      community = find_community(category_id)
      subject = subject_guardian(username)
      permissions = Permissions.new(subject)
      rights =
        permissions.for_target(
          %w[community.view community.manage logo.use logo.generate_qr logo.create_invitation],
          target: community,
        )
      categories = [community, *visible_subcategories(community)]
      # Apply Discourse's posting scopes to the visible set in two queries.
      ids = categories.map(&:id)
      reply_category_ids =
        if !subject.is_anonymous? && subject.can_create_post?(nil)
          Category.post_create_allowed(subject).where(id: ids).pluck(:id).to_set
        else
          Set.new
        end
      topic_category_ids =
        if subject.can_create_topic?(nil)
          Category.topic_create_allowed(subject).where(id: ids).pluck(:id).to_set
        else
          Set.new
        end
      can_open_creation = permissions.allowed?("community.create", target: subject.user)
      report = {
        category_id: community.id,
        username: subject.user.username,
        community_access: rights.fetch("community.view"),
        can_open_creation: can_open_creation,
        can_create_community: can_open_creation && ProvisionCommunity.moderation_enabled?,
        is_default_community: permissions.default_category == community,
        can_join_lobby: permissions.allowed?("lobby.join", target: community),
        can_use_logo: rights.fetch("logo.use"),
        can_generate_qr: rights.fetch("logo.generate_qr"),
        can_create_qr_invitation: rights.fetch("logo.create_invitation"),
        can_manage: rights.fetch("community.manage"),
        member_operations: permissions.member_operations(community),
        is_group_owner: ModeratorOwnership.owner?(community.community_group, subject.user),
        categories:
          categories.map do |category|
            can_view = subject.can_see_category?(category)
            category_data(category).merge(
              can_view: can_view,
              assigned_reviewer:
                permissions.allowed?("review.sidebar", target: category, root: community),
              can_review: permissions.allowed?("review.queue", target: category, root: community),
              can_edit: permissions.allowed?("category.edit", target: category, root: community),
              can_reply: can_view && reply_category_ids.include?(category.id),
              can_create_topic: can_view && topic_category_ids.include?(category.id),
              can_moderate:
                can_view &&
                  (
                    subject.is_staff? || subject.user.has_trust_level?(TrustLevel[4]) ||
                      subject.is_category_group_moderator?(category)
                  ),
            )
          end,
      }
      report[:post] = post_access(permissions, categories, post_id) if post_id
      report
    end

    def find_community(category_id)
      category = communities.find_by(id: category_id)
      unless category && @permissions.allowed?("community.view", target: category)
        raise Discourse::NotFound
      end
      category
    end

    def visible_categories(category_id)
      community = find_community(category_id)
      [community, *visible_subcategories(community).reject(&:category_community_group)]
    end

    def subject_guardian(username)
      actor = @guardian.user
      return @guardian if username.nil? || actor.username.casecmp?(username)

      raise Discourse::InvalidAccess unless @guardian.is_admin?
      subject = User.find_by(username_lower: username.downcase)
      raise Discourse::NotFound unless subject

      Guardian.new(subject)
    end

    def visible_topics(ids)
      @guardian.visible_topic_scope(Topic.listable_topics.where(category_id: ids))
    end

    def visible_post(ids, post_id)
      # Direct post lookup includes readable unlisted topics.
      posts = Post.where(topic_id: visible_topics(ids).select(:id))
      @guardian.filter_visible_posts(posts).find_by(id: post_id) || raise(Discourse::NotFound)
    end

    private

    # Restrict lookup to the caller's visible community before evaluating the
    # subject. A linked child has its own community and must be queried there.
    def post_access(permissions, categories, post_id)
      raise Discourse::NotFound unless post_id.is_a?(Integer) && post_id.positive?
      root = categories.first
      ids = categories.filter_map { |c| c.id if c == root || !c.category_community_group }
      post = visible_post(ids, post_id)

      {
        post_id: post.id,
        can_manage_community_post: permissions.post_root(post) == root,
        can_read_handout: CommunityHandout.available?(root, post, permissions),
        can_modify_office_post: permissions.allowed?("office.modify_post", target: post, root:),
        can_assign: permissions.allowed?("assignments.change_post", target: post, root:),
      }
    end

    def communities
      Category.joins(:community_group).includes(:community_group, :category_moderation_groups)
    end

    def visible_subcategories(community)
      community
        .subcategories
        .preload(:category_community_group)
        .order(:id)
        .select { |category| @guardian.can_see_category?(category) }
    end

    def category_data(category)
      { category_id: category.id, name: category.name, slug: category.slug }
    end

    def community_data(category)
      category_data(category).merge(dashboard_path: "/zlb-community/c/#{category.id}/dashboard")
    end
  end
end
