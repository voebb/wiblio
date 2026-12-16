# frozen_string_literal: true

module ZlbCommunity
  module AboutControllerExtension
    extend ActiveSupport::Concern

    included { before_action :check_wiblio_about_page, only: :index }

    private

    def check_wiblio_about_page
      if SiteSetting.zlb_community_enabled && SiteSetting.wiblio_hide_about_page
        raise Discourse::NotFound
      end
    end
  end
end
