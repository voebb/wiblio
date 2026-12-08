# frozen_string_literal: true

module ::ZlbCommunity
  class BaseController < ::ApplicationController
    requires_plugin PLUGIN_NAME

    skip_before_action :check_xhr
    before_action :ensure_logged_in
    before_action :fetch_category_and_group
    before_action :ensure_community_member
    before_action :ensure_can_see_category!

    private

    def fetch_category_and_group
      @category = Category.includes(:community_group).find_by(id: params[:category_id].to_i)
      @group = @category&.community_group

      raise Discourse::NotFound if @category.blank? || @group.blank?
    end

    def ensure_community_member
      moderation_group_ids =
        SiteSetting.enable_category_group_moderation? ? @category.moderating_group_ids : []
      unless current_user.staff? || current_user.in_any_groups?([@group.id, *moderation_group_ids])
        raise Discourse::InvalidAccess
      end
    end

    def ensure_can_see_category!
      guardian.ensure_can_see!(@category)
    end
  end
end
