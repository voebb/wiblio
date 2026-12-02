# frozen_string_literal: true

module ::ZlbCommunity
  class EventSerializer < ZlbCommunity.events_namespace::BasicEventSerializer
    attributes :name, :id, :category_id, :chat_enabled

    def name
      object.name || object.post&.topic&.title
    end

    def category_id
      object.post.topic.category_id
    end
  end
end
