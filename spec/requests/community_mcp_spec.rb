# frozen_string_literal: true

RSpec.describe "Wiblio community tools over MCP" do
  fab!(:managers, :group)
  fab!(:manager, :user)
  fab!(:reader, :user)

  let(:read_scope) { "mcp:wiblio:read" }
  let(:write_scope) { "mcp:wiblio:write" }
  let(:assignments_write_scope) { "mcp:wiblio:assignments:write" }
  let(:members_write_scope) { "mcp:wiblio:members:write" }
  let(:tool_names) do
    %w[
      wiblio_list_communities
      wiblio_list_community_assignments
      wiblio_get_community
      wiblio_check_community_access
      wiblio_preview_community
      wiblio_create_community
      wiblio_set_community_assignment
      wiblio_set_community_membership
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
    SiteSetting.assign_enabled = true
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

  it "registers eight tools and leaves disclosure to MCP capabilities" do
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
    ).to match_array(
      tool_names -
        %w[wiblio_create_community wiblio_set_community_assignment wiblio_set_community_membership],
    )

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

  it "lists active assignments with a read-only token and applies native Assign visibility" do
    expose_tools
    SiteSetting.assigns_public = false
    SiteSetting.assign_allowed_on_groups = managers.id.to_s
    SiteSetting.enable_assign_status = true
    community = ZlbCommunity::ProvisionCommunity.call(name: "MCP Zuweisungen", user: manager)
    topic = Fabricate(:topic, category: community)
    Assignment.create!(
      topic: topic,
      target: topic,
      assigned_to: manager,
      assigned_by_user: Discourse.system_user,
      note: "Private internal annotation",
    )
    token = token_for(manager, read_scope)
    name = "wiblio_list_community_assignments"

    call_tool(token, name, category_id: community.id)
    expect(response.status).to eq(200)
    expect(result.fetch("topics")).to contain_exactly(
      include(
        "topic_id" => topic.id,
        "assignments" => [
          include(
            "assignee_type" => "user",
            "assignee_label" => manager.username,
            "post_number" => nil,
            "status" => Assignment.default_status,
          ),
        ],
      ),
    )
    expect(response.body).not_to include("Private internal annotation")

    SiteSetting.assign_allowed_on_groups = ""
    call_tool(token, name, category_id: community.id)
    expect(result.fetch("topics")).to be_empty

    SiteSetting.assign_enabled = false
    request_mcp(token, "tools/list")
    expect(response.parsed_body.dig("result", "tools").pluck("name")).not_to include(name)
  end

  describe "setting a community assignment" do
    let(:community) { ZlbCommunity::ProvisionCommunity.call(name: "MCP Aufgaben", user: manager) }
    let(:topic) { Fabricate(:post, topic: Fabricate(:topic, category: community)).topic }
    let(:name) { "wiblio_set_community_assignment" }
    let(:manager_assignee) { { assignee_type: "user", assignee_label: manager.username } }
    let(:change_args) do
      {
        category_id: community.id,
        topic_id: topic.id,
        expected_assignee: nil,
        assignee: manager_assignee,
        confirm_change: true,
      }
    end

    before do
      expose_tools
      SiteSetting.assign_allowed_on_groups = managers.id.to_s
    end

    it "requires a separate scope and explicit confirmation" do
      token = token_for(manager, read_scope, write_scope)
      request_mcp(token, "tools/list")
      expect(response.parsed_body.dig("result", "tools").pluck("name")).not_to include(name)

      expect { call_tool(token, name, change_args) }.not_to change(Assignment, :count)
      expect(response.status).to eq(403)
      expect(response.headers["WWW-Authenticate"]).to include(assignments_write_scope)

      token = token_for(manager, assignments_write_scope)
      call_tool(token, name, change_args.except(:confirm_change))
      expect(response.parsed_body.dig("error", "code")).to eq(-32_602)
      expect(Assignment.find_by(target: topic)).to be_nil
    end

    it "assigns, retries, moves and clears a topic using its expected current assignee" do
      SiteSetting.enable_assign_status = true
      token = token_for(manager, assignments_write_scope)
      call_tool(token, name, change_args)
      expect(result).to include(
        "changed" => true,
        "assignee" => manager_assignee.stringify_keys,
        "status" => Assignment.default_status,
      )
      assignment = Assignment.find_by!(target: topic)
      expect(assignment.assigned_by_user).to eq(manager)
      assignment.update!(note: "Keep this in the assignment")

      expect { call_tool(token, name, change_args) }.not_to change { assignment.reload.updated_at }
      expect(result).to include("changed" => false)

      SiteSetting.enable_assign_status = false
      call_tool(token, name, change_args)
      expect(result).to include("changed" => false, "status" => nil)
      expect(assignment.reload.status).to eq(Assignment.default_status)
      SiteSetting.enable_assign_status = true

      admin = Fabricate(:admin)
      replacement = { assignee_type: "user", assignee_label: admin.username }
      call_tool(token, name, change_args.merge(assignee: replacement))
      expect(response.parsed_body.dig("result", "isError")).to eq(true)
      expect(assignment.reload.assigned_to).to eq(manager)

      call_tool(
        token,
        name,
        change_args.merge(expected_assignee: manager_assignee, assignee: replacement),
      )
      expect(result).to include("changed" => true, "assignee" => replacement.stringify_keys)
      expect(response.body).not_to include("Keep this in the assignment")
      expect(Assignment.find_by!(target: topic).note).to eq("Keep this in the assignment")

      clear = change_args.merge(expected_assignee: replacement, assignee: nil)
      call_tool(token, name, clear)
      expect(result).to include("changed" => true, "assignee" => nil, "status" => nil)
      expect(Assignment.find_by(target: topic)).to be_nil
      call_tool(token, name, clear)
      expect(result).to include("changed" => false, "assignee" => nil)
    end

    it "supports a category-scoped group assignment on a visible reply" do
      SiteSetting.assign_allowed_on_groups = ""
      child = Category.where(parent_category_id: community.id).order(:id).first!
      child.custom_fields[
        DiscourseAssign::AssignmentPermissions::CATEGORY_ADDITIONAL_ASSIGN_ALLOWED_GROUPS
      ] = managers.id.to_s
      child.save_custom_fields
      reply = Fabricate(:post, topic: Fabricate(:topic, category: child))
      group_assignee = { assignee_type: "group", assignee_label: managers.name }

      call_tool(
        token_for(manager, assignments_write_scope),
        name,
        change_args.merge(
          topic_id: reply.topic_id,
          post_number: reply.post_number,
          assignee: group_assignee,
        ),
      )
      expect(result).to include(
        "changed" => true,
        "assignee" => group_assignee.stringify_keys,
        "post_number" => reply.post_number,
      )
      expect(Assignment.find_by!(target: reply).assigned_to).to eq(managers)
      expect(Assignment.find_by(target: reply.topic)).to be_nil
    end

    it "rejects cross-community targets, private messages, hidden posts and missing Assign rights" do
      token = token_for(manager, assignments_write_scope)
      outside = Fabricate(:topic)
      private_message = Fabricate(:private_message_topic, category: community, user: manager)
      SiteSetting.whispers_allowed_groups = Group::AUTO_GROUPS[:staff].to_s
      whisper = Fabricate(:post, topic:, post_type: Post.types[:whisper])

      [
        change_args.merge(topic_id: outside.id),
        change_args.merge(topic_id: private_message.id),
        change_args.merge(post_number: whisper.post_number),
      ].each do |arguments|
        expect { call_tool(token, name, arguments) }.not_to change(Assignment, :count)
        expect(response.parsed_body.dig("result", "isError")).to eq(true)
      end

      SiteSetting.assign_allowed_on_groups = ""
      SiteSetting.assigns_public = true
      expect { call_tool(token, name, change_args) }.not_to change(Assignment, :count)
      expect(response.status).to eq(403)
    end
  end

  describe "setting community membership" do
    let(:community) do
      ZlbCommunity::ProvisionCommunity.call(name: "MCP Mitgliedschaft", user: manager)
    end
    let(:group) { community.reload.community_group }
    let(:name) { "wiblio_set_community_membership" }
    let(:membership_args) do
      { category_id: community.id, username: reader.username, member: true, confirm_change: true }
    end

    before { expose_tools }

    it "requires its own OAuth permission and explicit confirmation" do
      token = token_for(manager, read_scope, write_scope, assignments_write_scope)
      request_mcp(token, "tools/list")
      expect(response.parsed_body.dig("result", "tools").pluck("name")).not_to include(name)

      call_tool(token, name, membership_args)
      expect(response.status).to eq(403)
      expect(response.headers["WWW-Authenticate"]).to include(members_write_scope)
      expect(group.users).not_to include(reader)

      token = token_for(manager, members_write_scope)
      call_tool(token, name, membership_args.merge(confirm_change: false))
      expect(response.parsed_body.dig("error", "code")).to eq(-32_602)
      expect(group.users).not_to include(reader)
    end

    it "changes only regular membership and handles repeated confirmed requests" do
      token = token_for(manager, members_write_scope)
      moderation_group = community.category_moderation_groups.first.group

      call_tool(token, name, membership_args.merge(username: reader.username.upcase))
      expect(result).to eq(
        "category_id" => community.id,
        "group_id" => group.id,
        "username" => reader.username,
        "member" => true,
        "changed" => true,
      )
      expect(group.group_users.find_by!(user: reader)).not_to be_owner
      expect(moderation_group.users.exists?(reader.id)).to eq(false)

      expect { call_tool(token, name, membership_args) }.not_to change(GroupHistory, :count)
      expect(result).to include("member" => true, "changed" => false)

      remove = membership_args.merge(member: false)
      call_tool(token, name, remove)
      expect(result).to include("member" => false, "changed" => true)
      expect(group.users.exists?(reader.id)).to eq(false)
      expect { call_tool(token, name, remove) }.not_to change(GroupHistory, :count)
      expect(result).to include("member" => false, "changed" => false)
      expect(group.group_users.find_by!(user: manager)).to be_owner
    end

    it "honors the native group-edit policy even for a community member with the scope" do
      group.add(reader)
      token = token_for(reader, members_write_scope)
      another = Fabricate(:user)
      call_tool(token, name, membership_args.merge(username: another.username))
      expect(response.status).to eq(403)
      expect(group.users.exists?(another.id)).to eq(false)
    end

    it "protects owners and refuses groups with a category moderation role" do
      token = token_for(manager, members_write_scope)
      call_tool(token, name, membership_args.merge(username: manager.username, member: false))
      expect(response.parsed_body.dig("result", "isError")).to eq(true)
      expect(group.group_users.find_by!(user: manager)).to be_owner

      CategoryModerationGroup.create!(category: community, group:)
      call_tool(token, name, membership_args)
      expect(response.parsed_body.dig("result", "isError")).to eq(true)
      expect(group.users.exists?(reader.id)).to eq(false)
    end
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
