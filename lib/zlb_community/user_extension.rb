# frozen_string_literal: true
module ZlbCommunity
  module UserExtension
    def can_create_zlb_community?
      SiteSetting.zlb_community_enabled? &&
        (admin? || in_any_groups?(SiteSetting.zlb_community_creation_allowed_groups_map))
    end

    def default_community_category
      return if admin? || moderator?

      guardian = Guardian.new(self)
      ids = CategoryCommunityGroup.where(group_id: groups.select(:id)).select(:category_id)
      member = Category.secured(guardian).where(id: ids).order(:id).first
      return member if member || !SiteSetting.enable_category_group_moderation?

      Category
        .secured(guardian)
        .where(id: guardian.moderated_category_ids.to_a)
        .where(id: CategoryCommunityGroup.select(:category_id))
        .order(:id)
        .first
    end
  end
end
