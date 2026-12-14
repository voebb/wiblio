# frozen_string_literal: true

module ::ZlbCommunity
  module CommunityJoinValidation
    extend ActiveSupport::Concern

    included do
      after_create { ModeratorOwnership.sync_source!(group_id) }
      after_destroy { ModeratorOwnership.sync_source!(group_id) }

      before_update do
        if will_save_change_to_owner? && !owner?
          ModeratorOwnership.ensure_not_moderators!(group, [user_id])
        end
      end

      before_destroy do
        ModeratorOwnership.ensure_not_moderators!(group, [user_id]) unless destroyed_by_association
      end

      before_save do
        if SiteSetting.zlb_community_enabled? &&
             (will_save_change_to_user_id? || will_save_change_to_group_id?) && group_id && user_id
          CommunityMembership.check_join!(group_id, [user_id])
        end
      end
    end
  end
end
