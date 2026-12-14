# frozen_string_literal: true

module ::ZlbCommunity
  # GroupOwnerManager uses update_all, bypassing GroupUser callbacks.
  module CommunityOwnerGuard
    def remove
      return super unless SiteSetting.zlb_community_enabled? && guardian.is_staff?
      return super unless CategoryCommunityGroup.exists?(group_id: group.id)
      Group.transaction do
        group.lock!
        ModeratorOwnership.ensure_not_moderators!(group, authorized_users.map(&:id))
        super
      end
    end
  end
end
