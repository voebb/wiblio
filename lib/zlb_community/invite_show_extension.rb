# frozen_string_literal: true
module ZlbCommunity
  module InviteShowExtension
    def show_invite(invite)
      store_preloaded(
        "invite_communities",
        MultiJson.dump(
          invite
            .groups
            .joins(:category_community_group)
            .map { |g| { id: g.community_category.id, name: g.community_category.name } },
        ),
      )

      super
    end
  end
end
