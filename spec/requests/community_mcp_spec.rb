# frozen_string_literal: true

require_relative "../support/community_access_cases"
require_relative "../support/mcp_request_helpers"

RSpec.describe "Wiblio community tools over MCP" do
  include_context "with a Wiblio MCP client"

  fab!(:reader, :user)

  let(:read_scope) { "mcp:wiblio:read" }
  let(:write_scope) { "mcp:wiblio:write" }
  let(:assignments_write_scope) { "mcp:wiblio:assignments:write" }
  let(:members_write_scope) { "mcp:wiblio:members:write" }
  let(:moderation_read_scope) { "mcp:moderation:read" }
  let(:moderation_write_scope) { "mcp:wiblio:moderation:write" }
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
      wiblio_list_community_reviewables
      wiblio_resolve_community_reviewable
      wiblio_set_community_review_claim
      wiblio_list_mcp_activity
      wiblio_find_site_settings
    ]
  end

  before do
    SiteSetting.enable_category_group_moderation = true
    SiteSetting.assign_enabled = true
    SiteSetting.zlb_community_creation_allowed_groups = managers.id.to_s
  end

  def expose_tools
    tool_names.each do |name|
      McpPrimitive.find_or_initialize_by(kind: "tool", identifier: name).update!(enabled: true)
    end
  end

  it "registers thirteen tools and leaves disclosure to MCP capabilities" do
    registered = DiscourseMcp.registry.all(:tool).map(&:identifier)
    expect(registered.grep(/^wiblio_/)).to match_array(tool_names)

    token = token_for(manager, read_scope, write_scope)
    request_mcp(token, "tools/list")
    expect(response.status).to eq(200)
    expect(response.parsed_body.dig("result", "tools").pluck("name").grep(/^wiblio_/)).to be_empty
  end

  it "previews and lists with a read-only token and denies a write even when confirmed" do
    expose_tools
    token = token_for(manager, read_scope)
    request_mcp(token, "tools/list")
    expect(response.status).to eq(200)
    readable_tools = %w[
      wiblio_check_community_access
      wiblio_get_community
      wiblio_list_communities
      wiblio_preview_community
    ]
    if defined?(DiscourseAssign::McpTopicAssignments)
      readable_tools << "wiblio_list_community_assignments"
    end
    expect(
      response.parsed_body.dig("result", "tools").pluck("name").grep(/^wiblio_/),
    ).to match_array(readable_tools)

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

  it "lists active assignments with a read-only token and applies native Assign visibility",
     if: defined?(DiscourseAssign::McpTopicAssignments) do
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

  describe "setting a community assignment", if: defined?(DiscourseAssign::McpTopicAssignments) do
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
      protected_result = response.parsed_body.fetch("result")
      call_tool(token, name, membership_args.merge(username: "unknown_person_42"))
      expect(response.parsed_body["result"]).to eq(protected_result)
      expect(group.users.exists?(reader.id)).to eq(false)
    end
  end

  describe "community moderation" do
    let(:community) { ZlbCommunity::ProvisionCommunity.call(name: "MCP Prüffälle", user: manager) }
    let(:child) { Category.where(parent_category_id: community.id).order(:id).first! }
    let(:list_tool) { "wiblio_list_community_reviewables" }
    let(:resolve_tool) { "wiblio_resolve_community_reviewable" }
    let(:claim_tool) { "wiblio_set_community_review_claim" }
    let(:flag) do
      Fabricate(
        :reviewable_flagged_post,
        category: child,
        topic: Fabricate(:topic, category: child),
      )
    end

    def resolve_args(reviewable, action_id)
      {
        category_id: community.id,
        reviewable_id: reviewable.id,
        action_id: action_id,
        expected_version: reviewable.version,
        confirm_change: true,
      }
    end

    before { expose_tools }

    it "allows an empty queue for a category moderator and denies an ordinary member" do
      call_tool(token_for(manager, moderation_read_scope), list_tool, category_id: community.id)
      expect(result).to include("pending_count" => 0, "reviewables" => [], "next_offset" => nil)

      community.community_group.add(reader)
      call_tool(token_for(reader, moderation_read_scope), list_tool, category_id: community.id)
      expect(response.status).to eq(403)
    end

    it "paginates only flags and queued posts in the community and omits private messages" do
      first = flag
      queued = Fabricate(:reviewable_queued_post_topic, category: community)
      outside = Fabricate(:category)
      Fabricate(
        :reviewable_flagged_post,
        category: outside,
        topic: Fabricate(:topic, category: outside),
      )
      private_topic = Fabricate(:private_message_topic, category: child, user: manager)
      Fabricate(:reviewable_flagged_post, category: child, topic: private_topic)
      Fabricate(:reviewable_user, category: community)
      first.reviewable_notes.create!(user: manager, content: "private reviewer note")

      token = token_for(Fabricate(:admin), moderation_read_scope)
      call_tool(token, list_tool, category_id: community.id, limit: 1)
      expect(response.body).not_to include("private reviewer note")
      expect(result.fetch("next_offset")).to eq(1)
      expect(result.fetch("pending_count")).to eq(2)
      found = result.fetch("reviewables").pluck("reviewable_id")
      call_tool(token, list_tool, category_id: community.id, limit: 1, offset: 1)
      expect(result.fetch("next_offset")).to be_nil
      expect(found + result.fetch("reviewables").pluck("reviewable_id")).to contain_exactly(
        first.id,
        queued.id,
      )
    end

    it "requires a separate write scope, a fresh version and confirmation to ignore a flag" do
      args = resolve_args(flag, "ignore_and_do_nothing")
      call_tool(token_for(manager, moderation_read_scope), resolve_tool, args)
      expect(response.status).to eq(403)
      expect(response.headers["WWW-Authenticate"]).to include(moderation_write_scope)

      token = token_for(manager, moderation_write_scope)
      call_tool(token, resolve_tool, args.except(:confirm_change))
      expect(response.parsed_body.dig("error", "code")).to eq(-32_602)

      call_tool(token, resolve_tool, args.merge(expected_version: flag.version + 1))
      expect(response.parsed_body.dig("result", "isError")).to eq(true)
      expect(flag.reload).to be_pending

      SiteSetting.reviewable_claiming = "required"
      call_tool(token, resolve_tool, args)
      expect(response.parsed_body.dig("result", "isError")).to eq(true)
      expect(flag.reload).to be_pending

      call_tool(token, claim_tool, claim_args(flag))
      expect(result).to include("changed" => true)
      call_tool(token, resolve_tool, args)
      expect(result).to include("status" => "ignored", "version" => args[:expected_version] + 1)
      expect(flag.reload).to be_ignored
      expect(ReviewableClaimedTopic.exists?(topic_id: flag.topic_id)).to eq(false)
      expect(flag.target).not_to be_trashed
    end

    def claim_args(reviewable, claimed: true)
      {
        category_id: community.id,
        reviewable_id: reviewable.id,
        claimed: claimed,
        confirm_change: true,
      }
    end

    it "shows a manual claim on every case for the topic and releases it once" do
      SiteSetting.reviewable_claiming = "optional"
      sibling = Fabricate(:reviewable_flagged_post, category: child, topic: flag.topic)
      call_tool(token_for(manager, moderation_read_scope), claim_tool, claim_args(flag))
      expect(response.status).to eq(403)

      token = token_for(manager, moderation_read_scope, moderation_write_scope)
      call_tool(token, claim_tool, claim_args(flag).except(:confirm_change))
      expect(response.parsed_body.dig("error", "code")).to eq(-32_602)

      call_tool(token, claim_tool, claim_args(flag))
      own_claim = { "user_id" => manager.id, "automatic" => false, "mine" => true }
      expect(result).to include(
        "changed" => true,
        "claim" => own_claim,
        "topic_id" => flag.topic_id,
      )
      expect(flag.history.claimed.count).to eq(1)
      expect(sibling.history.claimed.count).to eq(1)

      call_tool(token, list_tool, category_id: community.id)
      expect(result).to include("claiming" => "optional")
      expect(result.fetch("reviewables").pluck("claim")).to eq([own_claim, own_claim])

      call_tool(token, claim_tool, claim_args(sibling))
      expect(result).to include("changed" => false, "claim" => own_claim)
      expect(flag.history.claimed.count).to eq(1)

      call_tool(token, claim_tool, claim_args(sibling, claimed: false))
      expect(result).to include("changed" => true, "claim" => nil)
      call_tool(token, claim_tool, claim_args(flag, claimed: false))
      expect(result).to include("changed" => false, "claim" => nil)
      expect(flag.history.unclaimed.count).to eq(1)
    end

    it "protects a foreign or automatic claim and refuses a topicless or outside case" do
      SiteSetting.reviewable_claiming = "optional"
      token = token_for(manager, moderation_write_scope)
      foreign_claim = ReviewableClaimedTopic.create!(topic: flag.topic, user: reader)
      [true, false].each do |claimed|
        call_tool(token, claim_tool, claim_args(flag, claimed: claimed))
        expect(response.parsed_body.dig("result", "isError")).to eq(true)
        expect(foreign_claim.reload.user).to eq(reader)
      end

      foreign_claim.update!(user: manager, automatic: true)
      call_tool(token, claim_tool, claim_args(flag, claimed: false))
      expect(response.parsed_body.dig("result", "isError")).to eq(true)
      expect(foreign_claim.reload).to be_automatic

      queued = Fabricate(:reviewable_queued_post_topic, category: child)
      call_tool(token, claim_tool, claim_args(queued))
      expect(response.parsed_body.dig("result", "isError")).to eq(true)

      outside = Fabricate(:reviewable_flagged_post, category: Fabricate(:category))
      call_tool(token, claim_tool, claim_args(outside))
      expect(response.parsed_body.dig("result", "isError")).to eq(true)
      expect(ReviewableClaimedTopic.exists?(topic_id: outside.topic_id)).to eq(false)
    end

    it "does not offer or execute an action on a topic claimed by someone else" do
      SiteSetting.reviewable_claiming = "optional"
      ReviewableClaimedTopic.create!(topic: flag.topic, user: reader)
      token = token_for(manager, moderation_read_scope, moderation_write_scope)
      call_tool(token, list_tool, category_id: community.id)
      expect(result.fetch("reviewables").first.fetch("action_ids")).to be_empty
      call_tool(token, resolve_tool, resolve_args(flag, "ignore_and_do_nothing"))
      expect(response.parsed_body.dig("result", "isError")).to eq(true)
      expect(flag.reload).to be_pending
    end

    it "respects the native setting when manual claiming is disabled" do
      SiteSetting.reviewable_claiming = "disabled"
      token = token_for(manager, moderation_read_scope, moderation_write_scope)
      call_tool(token, claim_tool, claim_args(flag))
      expect(response.status).to eq(403)
      expect(ReviewableClaimedTopic.exists?(topic_id: flag.topic_id)).to eq(false)

      call_tool(token, list_tool, category_id: community.id)
      expect(result).to include("claiming" => "disabled")
      expect(result.fetch("reviewables").pluck("claim")).to eq([nil])
    end

    it "approves a queued post through native review and rejects a different category or action" do
      community.community_group.add(reader)
      queued =
        Fabricate(
          :reviewable_queued_post_topic,
          category: child,
          target_created_by: reader,
          payload: {
            raw: "Queued content for the Community review spec.",
            title: "Community review topic",
          },
        )
      args = resolve_args(queued, "approve_post")
      token = token_for(manager, moderation_write_scope)

      call_tool(token, resolve_tool, args.merge(action_id: "delete_and_block_user"))
      expect(response.parsed_body.dig("error", "code")).to eq(-32_602)

      outside = Fabricate(:reviewable_queued_post_topic)
      call_tool(token, resolve_tool, resolve_args(outside, "approve_post"))
      expect(response.parsed_body.dig("result", "isError")).to eq(true)
      expect(outside.reload).to be_pending

      call_tool(token, resolve_tool, args)
      expect(result).to include("status" => "approved", "reviewable_id" => queued.id)
      expect(queued.reload.target.topic.category).to eq(child)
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

  context "with separate community roles" do
    include_context "with separately moderated communities"

    before { expose_tools }

    def check_access(user)
      call_tool(token_for(user, read_scope), "wiblio_check_community_access", category_id: root.id)
      expect(response.status).to eq(200)
      result.fetch("categories").index_by { |row| row.fetch("category_id") }
    end

    it "distinguishes general staff access from a local sidebar assignment" do
      expect(check_access(admin).fetch(root.id)).to include(
        "can_review" => true,
        "assigned_reviewer" => false,
      )
      mods.add(admin)
      expect(check_access(admin).fetch(root.id)).to include(
        "can_review" => true,
        "assigned_reviewer" => true,
      )
      expect(check_access(admin).fetch(child.id)).to include(
        "can_review" => true,
        "assigned_reviewer" => false,
      )
    end

    it "reports review responsibility without disclosing cases under the ordinary read scope" do
      specialists.add(member)
      rows = check_access(member)
      expect(rows.fetch(root.id).fetch("can_review")).to eq(false)
      expect(rows.fetch(child.id).fetch("can_review")).to eq(true)
      expect(rows.fetch(child.id)).not_to have_key("pending_count")
      member.update!(trust_level: TrustLevel[4])
      expect(check_access(member).fetch(root.id)).to include(
        "can_moderate" => true,
        "can_review" => false,
      )
    end

    it "reports assignment rights for the named account on the exact post",
       if: defined?(DiscourseAssign::McpTopicAssignments) do
      SiteSetting.assign_enabled = true
      SiteSetting.assign_allowed_on_groups = ""
      token = token_for(admin, read_scope)
      args = { category_id: root.id, post_id: child_post.id, username: member.username }
      call_tool(token, "wiblio_check_community_access", args)
      expect(result.fetch("post").fetch("can_assign")).to eq(false)
      child.custom_fields[
        DiscourseAssign::AssignmentPermissions::CATEGORY_ADDITIONAL_ASSIGN_ALLOWED_GROUPS
      ] = members.id.to_s
      child.save_custom_fields
      call_tool(token, "wiblio_check_community_access", args)
      expect(result.fetch("post").fetch("can_assign")).to eq(true)
      SiteSetting.assign_enabled = false
      call_tool(token, "wiblio_check_community_access", args)
      expect(result.fetch("post").fetch("can_assign")).to eq(false)
    end

    it "does not turn a group owner into a moderator" do
      members.add_owner(member)
      expect(check_access(member).fetch(root.id).fetch("can_moderate")).to eq(false)
    end

    it "reports moderation for the assigned child only" do
      specialists.add(member)
      rows = check_access(member)
      expect(rows.fetch(root.id).fetch("can_moderate")).to eq(false)
      expect(rows.fetch(child.id).fetch("can_moderate")).to eq(true)
    end

    it "includes website moderation in general moderation" do
      members.add(moderator)
      expect(check_access(moderator).fetch(root.id).fetch("can_moderate")).to eq(true)
    end

    it "includes trust level four in general moderation" do
      member.update!(trust_level: TrustLevel[4])
      expect(check_access(member).fetch(root.id).fetch("can_moderate")).to eq(true)
    end

    let(:check_tool) { "wiblio_check_community_access" }

    it "reports the subject's entry and creation prerequisites independently" do
      token = token_for(admin, read_scope)
      args = { category_id: root.id, username: member.username }
      call_tool(token, check_tool, args)
      expect(result).to include(
        "is_default_community" => true,
        "can_open_creation" => false,
        "can_create_community" => false,
        "can_join_lobby" => false,
      )
      managers.add(member)
      SiteSetting.enable_category_group_moderation = false
      call_tool(token, check_tool, args)
      expect(result).to include("can_open_creation" => true, "can_create_community" => false)
      SiteSetting.enable_category_group_moderation = true
      call_tool(token, check_tool, args)
      expect(result).to include("can_open_creation" => true, "can_create_community" => true)
      call_tool(token, check_tool, category_id: root.id)
      expect(result).to include("can_create_community" => true, "is_default_community" => false)
    end

    it "reports the named account's optional actions without file contents or QR tokens" do
      ZlbCommunity::CommunityHandout.store!(root, child_post, "Internal.pdf", "test bytes")
      token = token_for(admin, read_scope)
      args = { category_id: root.id, username: member.username, post_id: child_post.id }
      call_tool(token, check_tool, args)
      expect(result).to include("can_generate_qr" => false, "can_create_qr_invitation" => false)
      expect(result.fetch("post")).to include(
        "can_read_handout" => true,
        "can_modify_office_post" => false,
      )
      expect(result.keys).not_to include("invite_url", "qr_modules")
      expect(result.fetch("post").keys).not_to include("filename", "body")
      call_tool(token, check_tool, args.merge(username: outsider.username))
      expect(result.fetch("post").fetch("can_read_handout")).to eq(false)
    end

    def compare_dashboard(user, manage:)
      call_tool(token_for(user, read_scope), check_tool, category_id: root.id)
      report = result
      expect(report).to include("community_access" => true, "can_manage" => manage)
      expect(report).not_to have_key("post")
      root_row = report.fetch("categories").find { |row| row.fetch("category_id") == root.id }
      expect(root_row).to include("can_moderate" => true, "can_edit" => manage)
      sign_in(user)
      get "#{url}/dashboard.json"
      expect(response.parsed_body.fetch("community").fetch("can_manage")).to eq(
        report.fetch("can_manage"),
      )
    end

    it "agrees with the dashboard for the root moderator" do
      mods.add(member)
      compare_dashboard(member, manage: true)
    end

    it "keeps site moderation separate from the dashboard's management right" do
      members.add(moderator)
      compare_dashboard(moderator, manage: false)
    end

    it "keeps TL4 moderation separate from the dashboard's management right" do
      member.update!(trust_level: TrustLevel[4])
      compare_dashboard(member, manage: false)
    end

    it "allows a visible local post to be moderated without granting category editing" do
      specialists.add(member)
      token = token_for(member, read_scope)
      call_tool(token, check_tool, category_id: root.id, post_id: child_post.id)
      report = result
      expect(report.fetch("can_manage")).to eq(false)
      expect(report.fetch("categories")).to all(include("can_edit" => false))
      expect(report.fetch("post")).to eq(
        "post_id" => child_post.id,
        "can_manage_community_post" => true,
        "can_assign" => false,
        "can_read_handout" => false,
        "can_modify_office_post" => false,
      )
      sign_in(member)
      get "/posts/#{child_post.id}.json"
      expect(response.parsed_body.fetch("can_manage_community_post")).to eq(true)
    end

    it "uses the named account's permissions rather than the requesting admin's permissions" do
      mods.add(member)
      token = token_for(admin, read_scope)
      call_tool(
        token,
        check_tool,
        category_id: root.id,
        username: member.username,
        post_id: child_post.id,
      )
      rows = result.fetch("categories").index_by { |row| row.fetch("category_id") }
      expect(result.fetch("can_manage")).to eq(true)
      expect(rows.fetch(root.id).fetch("can_edit")).to eq(true)
      expect(rows.fetch(child.id).fetch("can_edit")).to eq(false)
      expect(result.fetch("post").fetch("can_manage_community_post")).to eq(false)
    end

    it "does not report another account or allow a token missing the read scope" do
      call_tool(
        token_for(member, read_scope),
        check_tool,
        category_id: root.id,
        username: admin.username,
      )
      expect(response.status).to eq(403)
      call_tool(token_for(admin, write_scope), check_tool, category_id: root.id)
      expect(response.status).to eq(403)
    end

    it "distinguishes manual owners from category moderators across MCP and the dashboard" do
      members.add_owner(member)
      token = token_for(member, read_scope, members_write_scope)
      call_tool(token, check_tool, category_id: root.id)
      expect(result.fetch("is_group_owner")).to eq(true)
      expect(result.fetch("member_operations")).to contain_exactly("add_direct", "remove_direct")
      expect(result.fetch("can_manage")).to eq(false)
      call_tool(
        token,
        "wiblio_set_community_membership",
        category_id: root.id,
        username: outsider.username,
        member: true,
        confirm_change: true,
      )
      expect(result).to include("member" => true, "changed" => true)
      sign_in(member)
      get "#{url}/management.json"
      expect(response.status).to eq(403)
    end

    it "reports the named moderator's operations and does not transfer admin privileges" do
      mods.add(member)
      call_tool(
        token_for(admin, read_scope),
        check_tool,
        category_id: root.id,
        username: member.username,
      )
      expect(result.fetch("is_group_owner")).to eq(true)
      operations = result.fetch("member_operations")
      expect(operations).to match_array(%w[invite remove ban unblock add_direct remove_direct])
      sign_in(member)
      get "#{url}/management.json"
      expect(response.parsed_body.fetch("member_operations")).to match_array(
        operations - %w[add_direct remove_direct],
      )
    end

    it "honors a local block even when a group owner has the write scope" do
      members.add_owner(member)
      members.add(reader)
      mods.add(outsider)
      ZlbCommunity::CommunityMembership.new(Guardian.new(outsider), root).change!(
        ActionController::Parameters.new(
          operation: "ban",
          username: reader.username,
          reason: "Test",
        ),
      )
      call_tool(
        token_for(member, members_write_scope),
        "wiblio_set_community_membership",
        category_id: root.id,
        username: reader.username,
        member: true,
        confirm_change: true,
      )
      expect(response.status).to eq(403)
      expect(members.users.exists?(reader.id)).to eq(false)
    end

    it "does not report reply rights for an account in anonymous mode" do
      SiteSetting.allow_anonymous_mode = true
      shadow = Fabricate(:anonymous)
      members.add(shadow)
      guardian = Guardian.new(User.find(shadow.id))
      expect(guardian.is_anonymous?).to eq(true)
      expect(guardian.can_see_category?(root)).to eq(true)
      expect(guardian.can_post_in_category?(root)).to eq(false)

      call_tool(
        token_for(admin, read_scope),
        check_tool,
        category_id: root.id,
        username: shadow.username,
      )
      expect(result.fetch("categories")).to all(include("can_view" => true, "can_reply" => false))
    end

    it "matches direct post access for an unlisted topic in the moderator's own child" do
      specialists.add(member)
      child_post.topic.update!(visible: false)
      expect(child_post.topic.user_id).not_to eq(member.id)
      expect(Guardian.new(member).can_see_unlisted_topics?).to eq(false)

      call_tool(
        token_for(member, read_scope),
        check_tool,
        category_id: root.id,
        post_id: child_post.id,
      )
      report = response.parsed_body.dig("result", "structuredContent", "post")
      sign_in(member)
      get "/posts/#{child_post.id}.json"
      expect(response.parsed_body.fetch("can_manage_community_post")).to eq(true)
      expect(report).to eq(
        "post_id" => child_post.id,
        "can_manage_community_post" => true,
        "can_assign" => false,
        "can_read_handout" => false,
        "can_modify_office_post" => false,
      )
    end

    it "hides inaccessible communities and posts outside the visible community" do
      token = token_for(member, read_scope)
      call_tool(token, check_tool, category_id: other.id)
      expect(response.parsed_body.dig("result", "isError")).to eq(true)
      expect(response.body).not_to include(other.name)
      foreign = Fabricate(:post, topic: Fabricate(:topic, category: other))
      private_post = Fabricate(:post, topic: Fabricate(:private_message_topic, user: member))
      child_post.update!(hidden: true)
      [foreign, private_post, child_post].each do |post|
        call_tool(token, check_tool, category_id: root.id, post_id: post.id)
        expect(response.parsed_body.dig("result", "isError")).to eq(true)
        expect(response.parsed_body.fetch("result")).not_to have_key("structuredContent")
      end
    end
  end
end
