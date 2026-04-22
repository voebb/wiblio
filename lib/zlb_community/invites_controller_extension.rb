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
        return unless invite

        zlb_community = ZlbCommunity::CategoryCommunityGroup.find_by(group_id: invite.group_ids)
        return unless zlb_community

        welcome_path = "/zlb-community/c/#{zlb_community.category_id}/welcome"
        if current_user
          body = JSON.parse(response.body)
          body["redirect_to"] = welcome_path
          response.body = body.to_json
        else
          cookies[:destination_url] = welcome_path
        end
      end
    end
  end
end
