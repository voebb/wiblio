# frozen_string_literal: true

module ::ZlbCommunity
  class DashboardController < ZlbCommunity::BaseController
    def index
      # As this will be used as the main landing page for users, where users might
      # often get to with a full HTML request (not a client side naviation = json request),
      # we use `store_preloaded` here and `PreloadStore` on the ember side.
      # This prevents us from doing 2 requests to render the page and will speed things up.
      # This is also how Discourse core does it for the categories index.
      data = index_data
      respond_to do |format|
        format.html do
          store_preloaded("zlb-community-dashboard", MultiJson.dump(data))
          render "default/empty"
        end

        format.json { render json: data }
      end
    end

    private

    def index_data
      { community: { name: @group.name_full_preferred, category_id: @category.id } }
    end
  end
end
