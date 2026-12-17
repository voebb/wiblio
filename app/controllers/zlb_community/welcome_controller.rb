# frozen_string_literal: true

module ::ZlbCommunity
  class WelcomeController < ZlbCommunity::BaseController
    def show
      respond_to do |format|
        format.html do
          store_preloaded("zlb-community-welcome", MultiJson.dump(welcome_data))
          render "default/empty"
        end
        format.json { render json: welcome_data }
      end
    end

    def lobby
      respond_to do |format|
        format.html do
          store_preloaded("zlb-community-lobby", MultiJson.dump(lobby_data))
          render "default/empty"
        end
        format.json { render json: lobby_data }
      end
    end

    private

    def welcome_data
      events = current_events.to_a
      {
        community: community_data,
        events:
          serialize_data(
            events,
            ZlbCommunity::EventSerializer,
            root: nil,
            unavailable_lobbies: unavailable_lobbies(events.map(&:id)),
          ),
      }
    end

    # Regular event chats are independent of the permanent lobby configuration.
    def unavailable_lobbies(event_ids)
      ids = PermanentLobby.registered_event_ids(event_ids)
      ids.delete(community_permissions.lobby_event_id(@category)) if ids.any?
      ids
    end

    def lobby_data
      raise Discourse::NotFound unless PermanentLobby.plugins_available?
      guardian.ensure_can_see!(event.post)
      raise Discourse::NotFound if unavailable_lobbies([event.id]).include?(event.id)
      channel = Chat::Channel.find(event.chat_channel_id)
      channel_data = Chat::ChannelSerializer.new(channel, scope: guardian, root: false).as_json
      {
        channel: channel_data,
        community: community_data,
        topic: BasicTopicSerializer.new(event.post.topic, root: false),
      }
    end

    def event
      @event ||=
        ZlbCommunity.events_namespace::Event
          .joins(post: { topic: :category })
          .where(
            "topics.category_id = :id OR categories.parent_category_id = :id",
            id: @category.id,
          )
          .find(params[:event_id])
    end

    def community_data
      { name: @group.name_full_preferred, category_id: @category.id }
    end

    def current_events
      ZlbCommunity::CurrentCommunityEvents.call(@category, guardian:)
    end
  end
end
