# frozen_string_literal: true

module ZlbCommunity
  class CurrentCommunityEvents
    def self.call(...)
      new(...).call
    end

    def self.lobbies(category, guardian:, permanent_id:)
      return [] unless PermanentLobby.available?

      events = call(category, guardian:).where(chat_enabled: true).order(:id).to_a
      return [] if events.empty?

      registered = PermanentLobby.registered_event_ids(events.map(&:id))
      channels = {}
      if permanent_id
        channels[
          ZlbCommunity.events_namespace::Event.where(id: permanent_id).pick(:chat_channel_id)
        ] = nil
      end

      events.each do |event|
        next if registered.include?(event.id) || channels.key?(event.chat_channel_id)

        post = event.post
        next unless post && !post.hidden? && guardian.can_see_post?(post)

        channel = event.chat_channel
        next unless channel&.open? && channel.chatable_type == "Category"
        unless channel.chatable_id == post.topic.category_id &&
                 guardian.can_join_chat_channel?(channel)
          next
        end

        channels[channel.id] = {
          event_id: event.id,
          name: channel.name.presence || post.topic.title,
        }
      end
      channels.values.compact
    end

    def call
      ZlbCommunity.events_namespace::Event.where(id: event_ids).includes(
        :chat_channel,
        post: :topic,
      )
    end

    private_class_method :new

    private

    def initialize(category, guardian:)
      @category = category
      @guardian = guardian
    end

    attr_reader :category, :guardian

    def event_ids
      ZlbCommunity.events_namespace::EventDate
        .pending
        .not_expired
        .joins(event: { post: :topic })
        .where(topics: { category_id: category_ids })
        .where(starts_at: ..1.hour.from_now)
        .select(:event_id)
    end

    def category_ids
      Category
        .where(id: category.id)
        .or(Category.where(parent_category_id: category.id))
        .merge(Category.secured(guardian))
        .select(:id)
    end
  end
end
