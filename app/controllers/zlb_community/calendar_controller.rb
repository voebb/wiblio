# frozen_string_literal: true

module ::ZlbCommunity
  class CalendarController < ZlbCommunity::BaseController
    requires_plugin ::ZlbCommunity::EVENTS_PLUGIN

    before_action :ensure_post_events_enabled

    def index
      respond_to do |format|
        format.html { render "default/empty" }

        format.json { render json: { category: { id: @category.id } } }
      end
    end

    private

    def ensure_post_events_enabled
      raise Discourse::NotFound unless SiteSetting.discourse_post_event_enabled
    end
  end
end
