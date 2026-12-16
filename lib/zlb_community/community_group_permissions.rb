# frozen_string_literal: true

module ::ZlbCommunity
  module CommunityGroupPermissions
    extend ActiveSupport::Concern

    included do
      # Category#apply_permissions replaces the whole list. Only inspect the
      # final permissions, never a partially rebuilt list.
      after_commit on: %i[create destroy] do
        ModeratorOwnership.sync_linked_group!(group_id)
      end
    end
  end
end
