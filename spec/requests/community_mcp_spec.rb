# frozen_string_literal: true

RSpec.describe "Wiblio community tools over MCP" do
  fab!(:managers, :group)
  fab!(:manager, :user)
  fab!(:reader, :user)

  let(:read_scope) { "mcp:wiblio:read" }
  let(:write_scope) { "mcp:wiblio:write" }
  let(:tool_names) do
    %w[
      wiblio_list_communities
      wiblio_get_community
      wiblio_check_community_access
      wiblio_preview_community
      wiblio_create_community
    ]
  end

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
    SiteSetting.enable_category_group_moderation = true
    SiteSetting.mcp_server_enabled = true
    SiteSetting.zlb_community_creation_allowed_groups = managers.id.to_s
    managers.add(manager)
  end

  def expose_tools
    tool_names.each do |name|
      McpPrimitive.find_or_initialize_by(kind: "tool", identifier: name).update!(enabled: true)
    end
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

  it "registers five tools and leaves disclosure to MCP capabilities" do
    registered = DiscourseMcp.registry.all(:tool).map(&:identifier)
    expect(registered.grep(/^wiblio_/)).to match_array(tool_names)
    expect(DiscourseMcp.registry.find(:tool, "wiblio_create_community").default_enabled?).to eq(
      false,
    )
  end

  it "previews and lists with a read-only token and denies a write even when confirmed" do
    expose_tools
    token = token_for(manager, read_scope)
    request_mcp(token, "tools/list")
    expect(response.status).to eq(200)
    expect(
      response.parsed_body.dig("result", "tools").pluck("name").grep(/^wiblio_/),
    ).to match_array(tool_names - ["wiblio_create_community"])

    expect do
      call_tool(token, "wiblio_preview_community", name: "MCP Lesekreis")
    end.not_to change { [Category.count, Group.count, Topic.count] }
    expect(result).to include("name" => "MCP Lesekreis", "ready" => true)
    expect(result.fetch("sections").size).to eq(4)

    expect do
      call_tool(token, "wiblio_create_community", name: "MCP Lesekreis", confirm_change: true)
    end.not_to change(Category, :count)
    expect(response.status).to eq(403)
  end

  it "requires confirmation then calls the same provisioner and returns a usable community link" do
    expose_tools
    token = token_for(manager, read_scope, write_scope)

    expect do call_tool(token, "wiblio_create_community", name: "MCP Lesekreis") end.not_to change(
      Category,
      :count,
    )
    expect(response.parsed_body["error"]).to be_present

    expect do
      call_tool(token, "wiblio_create_community", name: "MCP Lesekreis", confirm_change: true)
    end.to change(Category, :count).by(5)
    expect(response.status).to eq(200)
    id = result.fetch("category_id")
    expect(result.fetch("dashboard_path")).to eq("/zlb-community/c/#{id}/dashboard")

    call_tool(token, "wiblio_get_community", category_id: id)
    expect(result.fetch("subcategories").size).to eq(4)
    call_tool(token, "wiblio_check_community_access", category_id: id)
    expect(result.fetch("categories")).to all(include("can_moderate" => true))
    call_tool(token, "wiblio_list_communities")
    expect(result.fetch("communities")).to contain_exactly(include("category_id" => id))

    expect do
      call_tool(token, "wiblio_create_community", name: " mcp lesekreis ", confirm_change: true)
    end.not_to change(Category, :count)
    expect(response.parsed_body.dig("result", "isError")).to eq(true)
    expect(manager.reload).to have_attributes(admin: false, moderator: false)
  end

  it "uses a separate creation policy even with a valid write-scope grant" do
    expose_tools
    extra_group = Fabricate(:group)
    extra_group.add(reader)
    McpGroupScope.create!(group: extra_group, scope: write_scope)
    authorization =
      DiscourseMcp::OAuth::AuthorizationGrant.create!(
        user: reader,
        client:,
        redirect_uri: client.redirect_uris.first,
        requested_scopes: [DiscourseMcp::INITIAL_SCOPE, write_scope],
      )
    token = McpOauthAccessToken.issue!(authorization:)

    expect do
      call_tool(token, "wiblio_create_community", name: "Unberechtigt", confirm_change: true)
    end.not_to change(Category, :count)
    expect(response.status).to eq(403)
  end
end
