# frozen_string_literal: true

module ::ZlbCommunity
  module InviteWelcome
    def self.path_for(invite)
      return if !SiteSetting.zlb_community_enabled || !invite

      community = ZlbCommunity::CategoryCommunityGroup.find_by(group_id: invite.group_ids)
      "/zlb-community/c/#{community.category_id}/welcome" if community
    end
  end
end
