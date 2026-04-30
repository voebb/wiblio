# frozen_string_literal: true

module ::ZlbCommunity
  class EventSerializer < DiscoursePostEvent::BasicEventSerializer
    attributes :name, :lobby_url

    def name
      object.name || object.post&.topic&.title
    end

    def lobby_url
      return unless object.chat_channel_id

      category_id = object.post.topic.category_id
      "/zlb-community/c/#{category_id}/event/#{object.id}/lobby"
    end
  end
end
