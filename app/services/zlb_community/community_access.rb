# frozen_string_literal: true

module ::ZlbCommunity
  class CommunityAccess
    def self.eligible?(guardian:, category:)
      return false unless guardian.authenticated?
      return true if guardian.is_staff?

      group_ids = [category.community_group.id]
      if SiteSetting.enable_category_group_moderation?
        group_ids.concat(category.moderating_group_ids)
      end
      guardian.user.in_any_groups?(group_ids)
    end
  end
end
