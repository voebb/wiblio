# frozen_string_literal: true

module ::ZlbCommunity
  class ManagementController < BaseController
    before_action :authorize_management, except: :image

    def show
      render json: @management.settings
    end

    def category
      category = @management.save_category!(params)
      render json: { id: category.id }
    rescue ActiveRecord::RecordInvalid => e
      render_json_error(e.record)
    end

    def image
      response.headers["Cache-Control"] = "private, no-store"
      send_data CommunityCover.read(@category), type: "image/jpeg", disposition: "inline"
    end

    def cover
      encoded = params.require(:cover_secret) unless params[:remove] == true
      @category.with_lock do
        @management.authorize_write!
        CommunityCover.save!(@category, current_user, encoded)
      end
      render json: success_json
    end

    def membership
      CommunityMembership.new(guardian, @category).change!(params)
      render json: success_json
    end

    private

    def authorize_management
      @management = CommunityManagement.new(guardian, @category, theme_id: @theme_id)
    end
  end
end
