# frozen_string_literal: true

module ::ZlbCommunity
  class BaseController < ::ApplicationController
    requires_plugin PLUGIN_NAME

    skip_before_action :check_xhr
    before_action :ensure_logged_in
    before_action :fetch_category_and_group
    before_action :ensure_community_access!

    private

    def fetch_category_and_group
      @category = Category.includes(:community_group).find_by(id: params[:category_id].to_i)
      @group = @category&.community_group

      raise Discourse::NotFound if @category.blank? || @group.blank?
    end

    def ensure_community_access!
      raise Discourse::InvalidAccess unless CommunityAccess.can_view?(guardian, @category)
    end
  end
end
