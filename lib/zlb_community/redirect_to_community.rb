# frozen_string_literal: true
module ZlbCommunity
  module RedirectToCommunity
    extend ActiveSupport::Concern

    included { before_action :redirect_root_non_staff }

    private

    def redirect_root_non_staff
      return unless request.path == "/"
      return unless request.format.html?
      return unless SiteSetting.zlb_community_enabled
      return unless current_user

      if current_user.default_community_category.present?
        redirect_to "/zlb-community/c/#{current_user.default_community_category.id}/dashboard"
      end
    end
  end
end
