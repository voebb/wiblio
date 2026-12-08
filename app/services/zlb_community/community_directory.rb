# frozen_string_literal: true

module ::ZlbCommunity
  class CommunityDirectory
    def self.list(guardian:, limit: 25, after_id: 0)
      new(guardian).list(limit: limit, after_id: after_id)
    end

    def self.details(guardian:, category_id:)
      new(guardian).details(category_id)
    end

    def self.access(guardian:, category_id:, username: nil)
      new(guardian).access(category_id, username)
    end

    def initialize(guardian)
      @guardian = guardian
      raise Discourse::InvalidAccess unless guardian.authenticated?
    end

    def list(limit:, after_id:)
      limit = limit.to_i.clamp(1, 100)
      visible =
        communities
          .where("categories.id > ?", after_id.to_i)
          .find_each(batch_size: 100)
          .lazy
          .select { |category| community_access?(@guardian, category) }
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

    def access(category_id, username)
      community = find_community(category_id)
      subject = subject_guardian(username)
      {
        category_id: community.id,
        username: subject.user.username,
        community_access: community_access?(subject, community),
        categories:
          [community, *visible_subcategories(community)].map do |category|
            can_view = subject.can_see_category?(category)
            category_data(category).merge(
              can_view: can_view,
              can_reply:
                can_view && subject.can_create_post?(nil) &&
                  subject.can_post_in_category?(category),
              can_create_topic: can_view && subject.can_create_topic_on_category?(category),
              can_moderate:
                can_view &&
                  (
                    subject.is_staff? || subject.user.has_trust_level?(TrustLevel[4]) ||
                      subject.is_category_group_moderator?(category)
                  ),
            )
          end,
      }
    end

    def member_group(category_id)
      find_community(category_id).community_group
    end

    def visible_categories(category_id)
      community = find_community(category_id)
      [community, *visible_subcategories(community)]
    end

    private

    def communities
      Category.joins(:community_group).includes(:community_group, :category_moderation_groups)
    end

    def find_community(category_id)
      category = communities.find_by(id: category_id)
      raise Discourse::NotFound unless category && community_access?(@guardian, category)
      category
    end

    def community_access?(guardian, category)
      guardian.can_see_category?(category) && CommunityAccess.eligible?(guardian:, category:)
    end

    def visible_subcategories(community)
      community.subcategories.order(:id).select { |category| @guardian.can_see_category?(category) }
    end

    def subject_guardian(username)
      actor = @guardian.user
      return @guardian if username.nil? || actor.username.casecmp?(username)

      raise Discourse::InvalidAccess unless @guardian.is_admin?
      subject = User.find_by(username_lower: username.downcase)
      raise Discourse::NotFound unless subject

      Guardian.new(subject)
    end

    def category_data(category)
      { category_id: category.id, name: category.name, slug: category.slug }
    end

    def community_data(category)
      category_data(category).merge(dashboard_path: "/zlb-community/c/#{category.id}/dashboard")
    end
  end
end
