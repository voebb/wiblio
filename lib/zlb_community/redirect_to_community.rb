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

      category = current_user.default_community_category
      redirect_to "/zlb-community/c/#{category.id}/dashboard" if category
    end
  end
end
