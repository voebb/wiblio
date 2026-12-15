# frozen_string_literal: true

module ::ZlbCommunity
  class CommunityAssignments
    def self.available?
      defined?(::DiscourseAssign::McpTopicAssignments) && SiteSetting.assign_enabled?
    end

    def self.list(guardian:, category_id:, limit: 25, after_topic_id: 0)
      new(guardian).list(category_id: category_id, limit: limit, after_topic_id: after_topic_id)
    end

    def initialize(guardian)
      @guardian = guardian
    end

    def list(category_id:, limit:, after_topic_id:)
      categories = CommunityDirectory.new(@guardian).visible_categories(category_id)
      limit = limit.to_i.clamp(1, 100)
      visible = assigned_topics(categories, after_topic_id).first(limit + 1)
      page = visible.first(limit)

      {
        category_id: categories.first.id,
        topics: page,
        next_after_topic_id: visible.size > limit ? page.last.fetch(:topic_id) : nil,
      }
    end

    private

    def assigned_topics(categories, after_topic_id)
      unless Permissions.new(@guardian).allowed?("assignments.list", target: categories.first)
        return []
      end
      category_ids = categories.map(&:id)

      topics =
        Topic
          .listable_topics
          .where(category_id: category_ids, deleted_at: nil)
          .where(id: ::Assignment.active.select(:topic_id))
          .where("topics.id > ?", after_topic_id.to_i)
      @guardian
        .discoverable_topic_scope(topics)
        .find_in_batches(batch_size: 100)
        .lazy
        .flat_map { |batch| serialize_batch(batch) }
    end

    def serialize_batch(topics)
      assignments = ::DiscourseAssign::McpTopicAssignments.for_topics(topics, guardian: @guardian)
      topics.filter_map do |topic|
        data = assignments[topic.id]
        next unless data

        {
          topic_id: topic.id,
          category_id: topic.category_id,
          title: topic.title,
          url: topic.url,
          assignments: serialize_assignments(data),
        }
      end
    end

    def serialize_assignments(data)
      direct = data[:assigned_to_user] || data[:assigned_to_group]
      assignments = []
      assignments << assignment_data(direct, nil, data[:assignment_status]) if direct
      data
        .fetch(:indirectly_assigned_to, {})
        .values
        .sort_by { |assignment| assignment.fetch(:post_number) }
        .each do |assignment|
          assignments << assignment_data(
            assignment.fetch(:assigned_to),
            assignment.fetch(:post_number),
            assignment[:assignment_status],
          )
        end
      assignments
    end

    def assignment_data(assignee, post_number, status)
      {
        assignee_type: assignee.key?(:username) ? "user" : "group",
        assignee_label: assignee[:username] || assignee.fetch(:name),
        post_number: post_number,
        status: status,
      }
    end
  end
end
