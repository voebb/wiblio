# frozen_string_literal: true

module ::ZlbCommunity
  class McpActivity
    class InvalidDateRange < StandardError
    end

    ACTIVITY_FIELDS = %i[
      id
      username
      client_name
      method
      tool
      outcome
      http_status
      duration_ms
      occurrences
    ].freeze

    def self.available?
      defined?(::McpActivityReport) &&
        McpActivityReport
          .instance_method(:initialize)
          .parameters
          .include?(%i[key filter_identifiers])
    end

    def self.list(
      guardian:,
      limit: 25,
      cursor: nil,
      filter: nil,
      outcome: nil,
      start_date: nil,
      end_date: nil
    )
      guardian.ensure_is_admin!

      last_day = end_date ? Date.iso8601(end_date) : Time.zone.today
      first_day =
        (
          if start_date
            Date.iso8601(start_date)
          else
            last_day - (McpActivityReport::DEFAULT_RANGE_DAYS - 1)
          end
        )
      raise InvalidDateRange if first_day > last_day

      report =
        McpActivityReport.new(
          limit: limit,
          cursor: cursor,
          filter: filter,
          filter_identifiers: false,
          outcome: outcome,
          start_date: first_day.iso8601,
          end_date: last_day.iso8601,
        ).call
      response = {
        start_date: first_day.iso8601,
        end_date: last_day.iso8601,
        next_cursor: report.fetch(:next_cursor),
        activity:
          report
            .fetch(:activity)
            .map do |entry|
              entry.slice(*ACTIVITY_FIELDS).merge(occurred_at: entry.fetch(:occurred_at).iso8601(3))
            end,
      }
      response[:metrics] = report.fetch(:metrics) if report.key?(:metrics)
      response
    rescue Date::Error
      raise InvalidDateRange
    end
  end
end
