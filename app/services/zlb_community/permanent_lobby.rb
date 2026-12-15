# frozen_string_literal: true

module ::ZlbCommunity
  # The host binding keeps a copied database from enabling another site's lobby.
  class PermanentLobby
    STORE = "wiblio-community-lobbies"

    # Classification must not depend on the host. A copied or disabled lobby
    # must never fall back to the ordinary event chat via its direct URL.
    def self.permanent_event?(event)
      location = event.post.topic.category
      [location.id, location.parent_category_id].compact.any? do |id|
        configuration(id)["event_id"].to_s == event.id.to_s
      end
    end

    def self.configuration(category_id)
      config = PluginStore.get(STORE, category_id.to_s)
      config.is_a?(Hash) ? config : {}
    end
    private_class_method :configuration

    def self.configured_id(category)
      config = configuration(category.id)
      id = config["event_id"]
      id if config["host"] == Discourse.current_hostname && id.is_a?(Integer) && id.positive?
    end

    def self.plugins_available?
      Discourse.plugins_by_name.key?("chat") &&
        Discourse.plugins_by_name.key?(ZlbCommunity::EVENTS_PLUGIN)
    end

    def self.visible_id(category, guardian)
      id = configured_id(category)
      unless id && plugins_available? && SiteSetting.chat_enabled &&
               SiteSetting.discourse_post_event_enabled
        return
      end
      return unless CommunityAccess.can_view?(guardian, category)
      unless guardian.is_admin? || guardian.user.in_any_groups?([category.community_group.id])
        return
      end

      event = ZlbCommunity.events_namespace::Event.visible.open.find_by(id: id)
      return unless event&.private? && event.chat_enabled?
      post = event.post
      return unless post && !post.hidden? && guardian.can_see_post?(post)

      location = post.topic.category
      return unless location&.read_restricted && category.read_restricted
      return unless location == category || CommunityAccess.local_child?(location, category)

      channel = event.chat_channel
      return unless channel&.open? && channel.chatable == location
      id if guardian.can_join_chat_channel?(channel)
    end
  end
end
