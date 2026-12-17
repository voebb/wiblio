# frozen_string_literal: true

module ::ZlbCommunity
  class ChatEmojisController < ::ApplicationController
    requires_plugin PLUGIN_NAME
    before_action :ensure_logged_in

    def index
      unless SiteSetting.enable_emoji? && defined?(::Chat::Channel) && SiteSetting.chat_enabled?
        raise Discourse::NotFound
      end
      channel = ::Chat::Channel.find(params[:channel_id])
      guardian.ensure_can_join_chat_channel!(channel)
      response.headers["Cache-Control"] = "private, no-store"
      render json: { emojis: CommunityEmoji.for_chat(guardian, channel) }
    end
  end
end
