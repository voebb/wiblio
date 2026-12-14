# frozen_string_literal: true

module ::ZlbCommunity
  class CategoryPostCounts
    def self.for(category:, guardian:)
      # Category.post_count is only refreshed periodically. Match the forum's
      # visible topics and leave out the category description topics.
      topics =
        Topic
          .listable_topics
          .visible
          .secured(guardian)
          .where
          .missing(:shared_draft)
          .where(category_id: Category.where(parent_category_id: category.id).select(:id))
          .where.not(id: Category.where.not(topic_id: nil).select(:topic_id))

      Post
        .secured(guardian)
        .joins(:topic)
        .merge(topics)
        .where(hidden: false, post_type: Post.types[:regular])
        .group("topics.category_id")
        .count
    end
  end
end
