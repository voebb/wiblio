# frozen_string_literal: true

module ::ZlbCommunity
  class EmojisController < BaseController
    before_action :load_emojis

    def index
      render json: { emojis: @emojis.catalog, limit: CommunityEmoji::LIMIT }
    end

    def show
      send_data @emojis.image(params[:id]), type: "image/png", disposition: "inline"
    end

    def create
      emoji =
        manage_emojis do
          @emojis.add!(current_user, params.require(:name), params.require(:image_secret))
        end
      render json: emoji, status: :created
    end

    def destroy
      manage_emojis { @emojis.remove!(current_user, params[:id]) }
      head :no_content
    end

    private

    def load_emojis
      raise Discourse::NotFound unless SiteSetting.enable_emoji?
      response.headers["Cache-Control"] = "private, no-store"
      @emojis = CommunityEmoji.new(@category.id)
    end

    def manage_emojis
      management = CommunityManagement.new(guardian, @category)
      @category.with_lock do
        management.authorize_write!
        yield
      end
    end
  end
end
