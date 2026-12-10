# frozen_string_literal: true

module ::ZlbCommunity
  class McpActivity
    class Report < ::McpActivityReport
      private

      def filtered_relation
        return super if filter.blank?

        # Matching hidden identifiers would reveal their presence in the metrics.
        relation = McpAuditLog.where(occurred_at: start_date.beginning_of_day..end_date.end_of_day)
        relation = relation.where(outcome:) if outcome
        pattern = "%#{ActiveRecord::Base.sanitize_sql_like(filter)}%"

        relation.left_joins(:user, :client).where(<<~SQL.squish, pattern:)
            users.username ILIKE :pattern OR
            mcp_oauth_clients.name ILIKE :pattern OR
            mcp_audit_logs.tool ILIKE :pattern
          SQL
      end
    end
  end
end
