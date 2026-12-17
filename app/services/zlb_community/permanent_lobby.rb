# frozen_string_literal: true

module ::ZlbCommunity
  # The host binding keeps a copied database from enabling another site's lobby.
  class PermanentLobby
    STORE = "wiblio-community-lobbies"

    # The registration belongs to the event even after a topic move or a host
    # change. Look up all cards at once. PluginStore also holds non-JSON values.
    EVENT_ID = Arel.sql("CASE WHEN type_name = 'JSON' THEN value::json ->> 'event_id' END")

    def self.registered_event_ids(ids)
      return Set.new if ids.empty?

      PluginStoreRow
        .where(plugin_name: STORE)
        .where("#{EVENT_ID} IN (?)", ids.map(&:to_s))
        .pluck(EVENT_ID)
        .to_set(&:to_i)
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

    def self.available?
      plugins_available? && Discourse.plugins_by_name[ZlbCommunity::EVENTS_PLUGIN].enabled? &&
        SiteSetting.chat_enabled && SiteSetting.discourse_post_event_enabled
    end

    def self.visible_id(category, guardian)
      id = configured_id(category)
      return unless id && available?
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
