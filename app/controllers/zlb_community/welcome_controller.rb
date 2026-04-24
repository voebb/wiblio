# frozen_string_literal: true

module ::ZlbCommunity
  class WelcomeController < ZlbCommunity::BaseController
    def show
      data = welcome_data
      respond_to do |format|
        format.html do
          store_preloaded("zlb-community-welcome", MultiJson.dump(data))
          render "default/empty"
        end
        format.json { render json: data }
      end
    end

    private

    def welcome_data
      {
        community: {
          name: @group.name_full_preferred,
          category_id: @category.id,
        },
        events: serialize_data(current_events, ZlbCommunity::EventSerializer, root: nil),
      }
    end

    def current_events
      ZlbCommunity::CurrentCommunityEvents.call(@category)
    end
  end
end
