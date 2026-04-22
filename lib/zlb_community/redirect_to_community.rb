# frozen_string_literal: true
module ZlbCommunity
  module RedirectToCommunity
    extend ActiveSupport::Concern

    included { before_action :redirect_root_non_staff, only: [:latest] }

    private

    def redirect_root_non_staff
      return unless request.format.html?
      return unless SiteSetting.zlb_community_enabled
      return unless current_user
      return if current_user.admin? || current_user.moderator?

      community_group = find_community_group

      if community_group.present?
        redirect_to "/zlb-community/c/#{community_group.community_category.id}/dashboard"
      end
    end

    def find_community_group
      current_user.groups.joins(:community_category).first
    end
  end
end
