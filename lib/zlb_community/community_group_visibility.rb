# frozen_string_literal: true

module ::ZlbCommunity
  # The sidebar opens two separate Discourse endpoints. Both must accept the
  # same readers, without enrolling moderators in the group or granting access
  # to its mailbox, settings, ownership or pending membership requests.
  module CommunityGroupVisibility
    def can_see_group?(group)
      super || Permissions.new(self).allowed?("members.read_directory", target: group)
    end

    def can_see_group_members?(group)
      super || Permissions.new(self).allowed?("members.read_directory", target: group)
    end
  end
end
