# frozen_string_literal: true

module ::ZlbCommunity
  class DashboardController < ::ApplicationController
    requires_plugin PLUGIN_NAME
    requires_login

    skip_before_action :check_xhr, only: [:index]
    before_action :fetch_category_and_group
    before_action :ensure_community_member
    before_action :ensure_can_see_category

    def index
      # As this will be used as the main landing page for users, where users might
      # often get to with a full HTML request (not a client side naviation = json request),
      # we use `store_preloaded` here and `PreloadStore` on the ember side.
      # This prevents us from doing 2 requests to render the page and will speed things up.
      # This is also how Discourse core does it for the categories index.

      respond_to do |format|
        format.html do
          store_preloaded(
            "zlb-community-dashboard",
            MultiJson.dump(
              { category: BasicCategorySerializer.new(@category, scope: guardian, root: false) },
            ),
          )
          render "default/empty"
        end

        format.json do
          render json: { category: serialize_data(@category, BasicCategorySerializer, root: nil) }
        end
      end
    end

    private

    def fetch_category_and_group
      @category = Category.includes(:community_group).find_by(id: params[:category_id].to_i)
      @group = @category&.community_group

      raise Discourse::NotFound if @category.blank? || @group.blank?
    end

    def ensure_community_member
      unless current_user.staff? || current_user.in_any_groups?([@group.id])
        raise Discourse::InvalidAccess
      end
    end

    def ensure_can_see_category
      return if guardian.can_see?(@category)

      raise Discourse::NotFound
    end
  end
end
