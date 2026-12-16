# frozen_string_literal: true

module ::ZlbCommunity
  module ModerationAssignment
    extend ActiveSupport::Concern

    included do
      after_save :sync_community_owners
      after_destroy :sync_community_owners
    end

    private

    def sync_community_owners
      return unless SiteSetting.zlb_community_enabled?
      if saved_change_to_category_id? && category_id_before_last_save
        ModeratorOwnership.sync_category!(category_id_before_last_save)
      end
      ModeratorOwnership.sync_category!(category_id)
      ModeratorOwnership.sync_linked_group!(group_id)
      if saved_change_to_group_id? && group_id_before_last_save
        ModeratorOwnership.sync_linked_group!(group_id_before_last_save)
      end
    end
  end
end
