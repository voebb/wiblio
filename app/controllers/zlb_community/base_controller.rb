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

    def community_permissions
      @community_permissions ||= Permissions.new(guardian)
    end

    def ensure_community_access!
      unless community_permissions.allowed?("community.view", target: @category)
        raise Discourse::InvalidAccess
      end
    end
  end
end
