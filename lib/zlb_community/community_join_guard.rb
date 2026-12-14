# frozen_string_literal: true

module ::ZlbCommunity
  # Core uses INSERT ... SELECT for bulk joins. A GroupUser callback alone misses them.
  module CommunityJoinGuard
    private

    def bulk_add_transaction(user_ids)
      return super if !SiteSetting.zlb_community_enabled? || @group.automatic?
      Group.transaction do
        CommunityMembership.check_join!(@group.id, user_ids)
        super.tap { |added| ModeratorOwnership.sync_source!(@group.id) if added.present? }
      end
    end

    def bulk_remove_transaction(user_ids)
      return super if !SiteSetting.zlb_community_enabled? || @group.automatic?
      Group.transaction do
        ModeratorOwnership.ensure_not_moderators!(@group, user_ids)
        super
        ModeratorOwnership.sync_source!(@group.id)
      end
    end
  end
end
