# frozen_string_literal: true

module ::ZlbCommunity
  # The sidebar opens two separate Discourse endpoints. Both must accept the
  # same readers, without enrolling moderators in the group or granting access
  # to its mailbox, settings, ownership or pending membership requests.
  module CommunityGroupVisibility
    def can_see_group?(group)
      super || CommunityAccess.can_read_directory?(self, group)
    end

    def can_see_group_members?(group)
      super || CommunityAccess.can_read_directory?(self, group)
    end
  end
end
