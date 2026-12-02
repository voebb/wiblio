# frozen_string_literal: true

module ::ZlbCommunity
  module InvitesControllerExtension
    extend ActiveSupport::Concern

    included do
      after_action :maybe_add_zlb_community_welcome_redirect, only: :perform_accept_invitation

      private

      def maybe_add_zlb_community_welcome_redirect
        return unless response.successful?

        invite = Invite.find_by(invite_key: params[:id])
        welcome_path = InviteWelcome.path_for(invite)
        return unless welcome_path

        destination = path(welcome_path)
        if current_user
          body = JSON.parse(response.body)
          body["redirect_to"] = destination
          response.body = body.to_json
        else
          cookies[:destination_url] = destination
        end
      end
    end
  end
end
