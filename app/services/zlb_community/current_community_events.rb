# frozen_string_literal: true

module ZlbCommunity
  class CurrentCommunityEvents
    def self.call(...)
      new(...).call
    end

    def call
      ZlbCommunity.events_namespace::Event.where(id: event_ids).includes(
        :chat_channel,
        post: :topic,
      )
    end

    private_class_method :new

    private

    def initialize(category)
      @category = category
    end

    attr_reader :category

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
        .select(:id)
    end
  end
end
