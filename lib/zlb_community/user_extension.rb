# frozen_string_literal: true
module ZlbCommunity
  module UserExtension
    def default_community_category
      return if admin? || moderator?

      groups.joins(:community_category).first&.community_category
    end
  end
end
