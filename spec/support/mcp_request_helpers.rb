# frozen_string_literal: true

RSpec.shared_context "with a Wiblio MCP client" do
  fab!(:managers, :group)
  fab!(:manager, :user)

  let(:client) do
    McpOauthClient.create!(
      client_id: "wiblio-request-spec",
      name: "Wiblio request spec",
      registration_type: "pre_registered",
      trust_state: "approved",
      redirect_uris: ["http://127.0.0.1/callback"],
    )
  end

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.mcp_server_enabled = true
    managers.add(manager)
  end

  def token_for(user, *scopes)
    scopes.each { |scope| McpGroupScope.find_or_create_by!(group: managers, scope:) }
    managers.add(user) unless user == manager
    authorization =
      DiscourseMcp::OAuth::AuthorizationGrant.create!(
        user:,
        client:,
        redirect_uri: client.redirect_uris.first,
        requested_scopes: [DiscourseMcp::INITIAL_SCOPE, *scopes],
      )
    McpOauthAccessToken.issue!(authorization:)
  end

  def request_mcp(token, method, params = {})
    headers = {
      "HTTP_AUTHORIZATION" => "Bearer #{token}",
      "CONTENT_TYPE" => "application/json",
      "HTTP_ACCEPT" => "application/json, text/event-stream",
      "HTTP_MCP_PROTOCOL_VERSION" => "2025-11-25",
    }
    post "/mcp", params: { jsonrpc: "2.0", id: 1, method:, params: }.to_json, headers:
  end

  def call_tool(token, name, arguments = {})
    request_mcp(token, "tools/call", { name:, arguments: })
  end

  def result
    response.parsed_body.fetch("result").fetch("structuredContent")
  end
end
