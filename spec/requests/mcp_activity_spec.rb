# frozen_string_literal: true

require_relative "../support/mcp_request_helpers"

RSpec.describe "Wiblio MCP activity" do
  include_context "with a Wiblio MCP client"

  fab!(:admin)
  let(:scope) { "mcp:wiblio:audit:read" }
  let(:tool) { "wiblio_list_mcp_activity" }

  before { McpPrimitive.create!(kind: "tool", identifier: tool, enabled: true) }

  it "requires the separate OAuth scope and a website administrator" do
    call_tool(token_for(admin, "mcp:wiblio:read"), tool)
    expect(response.status).to eq(403)
    expect(response.headers["WWW-Authenticate"]).to include(scope)

    call_tool(token_for(manager, scope), tool)
    expect(response.status).to eq(403)
    expect(response.parsed_body.dig("error", "message")).to eq("Not authorized")
  end

  it "uses the native audit filters and metrics with bounded metadata and a cursor" do
    now = Time.zone.now
    older =
      McpAuditLog.create!(
        occurred_at: now - 1.minute,
        client: client,
        method: "tools/call",
        tool: "audit-probe-call",
        outcome: "success",
        duration_ms: 20,
      )
    McpAuditLog.create!(
      occurred_at: now,
      method: "tools/call",
      tool: "unrelated-call",
      outcome: "success",
    )
    newer =
      McpAuditLog.create!(
        occurred_at: now,
        user: manager,
        client: client,
        method: "tools/call",
        tool: "audit-probe-call",
        outcome: "error",
        http_status: 400,
        duration_ms: 75,
        occurrences: 2,
        request_id: "hidden-audit-request",
        target: {
          detail: "hidden-audit-raw-data",
        },
      )

    token = token_for(admin, scope)
    call_tool(token, tool, filter: "audit-probe", limit: 1)
    expect(result).to include(
      "metrics" => {
        "tool_calls" => 3,
        "failed_tool_calls" => 2,
        "rate_limits" => 0,
        "p95_latency_ms" => 75,
      },
      "next_cursor" => newer.id,
    )
    expect(result.fetch("activity")).to contain_exactly(
      "id" => newer.id,
      "occurred_at" => newer.occurred_at.iso8601(3),
      "username" => manager.username,
      "client_name" => client.name,
      "method" => "tools/call",
      "tool" => "audit-probe-call",
      "outcome" => "error",
      "http_status" => 400,
      "duration_ms" => 75,
      "occurrences" => 2,
    )
    expect(response.body).not_to include(
      "hidden-audit-request",
      "hidden-audit-raw-data",
      client.client_id,
    )

    call_tool(token, tool, filter: "audit-probe", limit: 1, cursor: newer.id)
    expect(result.fetch("activity").pluck("id")).to eq([older.id])
    expect(result.fetch("next_cursor")).to be_nil
    expect(result).not_to have_key("metrics")

    call_tool(token, tool, filter: "audit-probe", outcome: "success")
    expect(result.fetch("activity").pluck("id")).to eq([older.id])

    ["hidden-audit-request", client.client_id].each do |identifier|
      call_tool(token, tool, filter: identifier)
      expect(result.fetch("activity")).to be_empty
      expect(result.dig("metrics", "tool_calls")).to eq(0)
    end
  end

  it "uses seven calendar days ending on the requested date and rejects a reversed range" do
    finish = 14.days.ago.to_date
    time = Time.zone.local(finish.year, finish.month, finish.day, 12)
    visible = McpAuditLog.create!(occurred_at: time - 6.days, outcome: "rate_limited")
    McpAuditLog.create!(occurred_at: time - 7.days, outcome: "rate_limited")
    McpAuditLog.create!(occurred_at: time + 1.day, outcome: "rate_limited")

    token = token_for(admin, scope)
    call_tool(token, tool, end_date: finish.iso8601)
    expect(result).to include("start_date" => (finish - 6).iso8601, "end_date" => finish.iso8601)
    expect(result.fetch("activity").pluck("id")).to eq([visible.id])
    expect(result.dig("metrics", "rate_limits")).to eq(1)
    expect(result.dig("metrics", "p95_latency_ms")).to be_nil

    call_tool(token, tool, start_date: (finish + 1).iso8601, end_date: finish.iso8601)
    expect(response.parsed_body.dig("result", "isError")).to eq(true)
  end
end
