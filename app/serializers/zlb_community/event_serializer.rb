# frozen_string_literal: true

module ::ZlbCommunity
  class EventSerializer < DiscoursePostEvent::BasicEventSerializer
    attributes :name, :chat_channel_url

    def name
      object.name || object.post&.topic&.title
    end

    def chat_channel_url
      object.chat_channel&.relative_url
    end
  end
end
