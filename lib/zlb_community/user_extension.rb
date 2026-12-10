# frozen_string_literal: true
module ZlbCommunity
  module UserExtension
    def can_create_zlb_community?
      SiteSetting.zlb_community_enabled? &&
        (admin? || in_any_groups?(SiteSetting.zlb_community_creation_allowed_groups_map))
    end

    def default_community_category
      return if admin? || moderator?

      groups.joins(:community_category).first&.community_category
    end
  end
end
