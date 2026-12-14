# frozen_string_literal: true

module ::ZlbCommunity
  class CommunityInvitationsController < ::ApplicationController
    requires_plugin PLUGIN_NAME
    before_action :ensure_logged_in

    def respond
      CommunityMembership.respond!(current_user, params[:category_id], params.require(:answer))
      render json: success_json
    end
  end
end
