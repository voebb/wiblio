# frozen_string_literal: true

module ::ZlbCommunity
  # The host binding keeps a copied database from enabling another site's lobby.
  class PermanentLobby
    STORE = "wiblio-community-lobbies"

    def self.configured_id(category)
      config = PluginStore.get(STORE, category.id.to_s)
      config["event_id"] if config && config["host"] == Discourse.current_hostname
    end

    def self.visible_id(category, guardian)
      id = configured_id(category)
      return unless id && SiteSetting.chat_enabled && SiteSetting.discourse_post_event_enabled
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
      return unless location.id == category.id || location.parent_category_id == category.id

      channel = event.chat_channel
      return unless channel&.open? && channel.chatable == location
      id if guardian.can_join_chat_channel?(channel)
    end
  end
end
