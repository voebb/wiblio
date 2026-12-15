# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe "Wiblio permission inspection" do
  include_context "with separately moderated communities"

  let(:endpoint) { "/admin/plugins/wiblio/permissions.json" }

  def check(permission, **params)
    post endpoint,
         params: { category_id: root.id, username: member.username, permission: }.merge(params),
         as: :json
  end

  it "never returns the catalog or another account's rights to a non-admin" do
    get endpoint
    expect(response.status).to be_in([403, 404])
    mods.add(member)
    [member, moderator].each do |actor|
      sign_in(actor)
      get endpoint
      expect(response.status).to eq(404)
      check("community.view", username: admin.username)
      expect(response.status).to eq(404)
      expect(response.body).not_to include(root.name)
    end
  end

  it "lists all registered actions and only the local children of a community" do
    sign_in(admin)
    get endpoint
    expect(response.status).to eq(200)
    expect(response.headers["Cache-Control"]).to include("no-store")
    data = response.parsed_body
    expect(data.keys).to contain_exactly("actions", "communities")
    expect(data.fetch("actions").pluck("id")).to match_array(
      ZlbCommunity::PermissionRegistry::RULES.keys,
    )
    expect(data["actions"]).to include(
      { "id" => "office.modify_post", "scope" => "post" },
      { "id" => "category.edit", "scope" => "category" },
      { "id" => "members.invite", "scope" => "community" },
    )
    expect(data.fetch("communities")).to include(
      {
        "id" => root.id,
        "name" => root.name,
        "children" => [{ "id" => child.id, "name" => child.name }],
      },
    )
    link_community(child, specialists)
    get endpoint
    expect(response.parsed_body["communities"]).to include(
      a_hash_including("id" => root.id, "children" => []),
      a_hash_including("id" => child.id),
    )
  end

  it "checks the selected account with the same rule as MCP and never changes membership" do
    sign_in(admin)
    expect { check("members.invite") }.not_to change(GroupUser, :count)
    expect(response.status).to eq(200)
    expect(response.headers["Cache-Control"]).to include("no-store")
    expect(response.parsed_body).to eq(
      "decision" => "denied",
      "reason" => "root_required",
      "management" => "category",
      "path" => "#{root.slug_url_without_id}/edit",
    )
    mods.add(member)
    check("members.invite")
    expect(response.parsed_body["decision"]).to eq("allowed")
    report =
      ZlbCommunity::CommunityDirectory.access(
        guardian: Guardian.new(admin),
        category_id: root.id,
        username: member.username,
      )
    expect(report[:member_operations]).to include("invite")
    check("category.edit", child_id: child.id)
    expect(response.parsed_body).to eq(
      "decision" => "denied",
      "reason" => "child_required",
      "management" => "category",
      "path" => "#{child.slug_url_without_id}/edit",
    )
    specialists.add(member)
    check("category.edit", child_id: child.id)
    expect(response.parsed_body["decision"]).to eq("allowed")
    specialists.remove(member)
    check("category.edit", child_id: child.id)
    expect(response.parsed_body["decision"]).to eq("denied")
  end

  it "rejects malformed, missing, unrelated and independently linked targets" do
    sign_in(admin)
    [
      { username: "" },
      { username: [member.username] },
      { permission: "send" },
      { category_id: "#{root.id}x" },
      { category_id: "9" * 24 },
      { child_id: false },
      { child_id: other.id },
      { child_id: child.id, permission: "members.invite" },
      { permission: "handout.read" },
      { username: "not-an-existing-account" },
      { target_id: child_post.id },
    ].each do |parameters|
      check("category.edit", **parameters)
      expect(response.status).to be_in([400, 404]), parameters.inspect
    end
    check("handout.read", target_id: child_post.id)
    expect(response.status).to eq(404)
    link_community(child, specialists)
    check("category.edit", child_id: child.id)
    expect(response.status).to eq(404)
  end

  it "only reports available handouts at the exact source without returning private content" do
    sign_in(admin)
    check("handout.read", child_id: child.id, target_id: child_post.id)
    expect(response.parsed_body["decision"]).to eq("denied")
    ZlbCommunity::CommunityHandout.store!(root, child_post, "Agenda.pdf", "synthetic")
    check("handout.read", child_id: child.id, target_id: child_post.id)
    expect(response.parsed_body).to eq(
      "decision" => "allowed",
      "management" => "category",
      "path" => "#{child.slug_url_without_id}/edit",
    )
    check("handout.read", child_id: child.id, target_id: child_post.id, username: outsider.username)
    expect(response.parsed_body["decision"]).to eq("denied")
    hidden = Fabricate(:private_message_post)
    check("handout.read", target_id: hidden.id)
    expect(response.status).to eq(404)
    expect(response.body).not_to include(hidden.raw)
  end

  it "distinguishes a disabled action from a missing role and checks the scope before reporting" do
    sign_in(admin)
    SiteSetting.reviewable_claiming = "disabled"
    check("review.claim", target_id: child_post.topic_id)
    expect(response.status).to eq(404)
    check("review.claim", child_id: child.id, target_id: child_post.topic_id)
    expect(response.parsed_body["decision"]).to eq("disabled")
    check("office.modify_post", child_id: child.id, target_id: child_post.id)
    expect(response.parsed_body["decision"]).to eq("disabled")
    check("members.read_directory")
    expect(response.parsed_body["decision"]).to eq("allowed")
    check("community.default", category_id: other.id)
    expect(response.parsed_body["decision"]).to eq("denied")
    check("community.default")
    expect(response.parsed_body["decision"]).to eq("allowed")
  end

  it "keeps the site-wide block list restricted to administrators" do
    sign_in(admin)
    mods.add(member)
    check("members.read_all_blocks")
    expect(response.parsed_body["decision"]).to eq("denied")
    check("members.read_all_blocks", username: admin.username)
    expect(response.parsed_body["decision"]).to eq("allowed")
  end

  it "checks every registered target type and returns only a decision and a management link" do
    sign_in(admin)
    item = Fabricate(:reviewable_flagged_post, category: child, topic: child_post.topic)
    get endpoint
    actions = response.parsed_body.fetch("actions")
    actions.each do |action|
      params = {}
      params[:child_id] = child.id unless action["scope"] == "community"
      case action["scope"]
      when "post"
        params[:target_id] = child_post.id
      when "topic"
        params[:target_id] = child_post.topic_id
      when "reviewable"
        params[:target_id] = item.id
      end
      check(action["id"], **params)
      expect(response.status).to eq(200), action["id"]
      expect(response.parsed_body.except("reason").keys).to contain_exactly(
        "decision",
        "management",
        "path",
      )
      if (reason = response.parsed_body["reason"])
        %w[en de].each do |locale|
          translations =
            YAML.safe_load_file(
              Rails.root.join("plugins/wiblio/config/locales/client.#{locale}.yml"),
            )
          expect(
            translations.dig(locale, "admin_js", "admin", "wiblio_permissions", "reasons", reason),
          ).to be_present,
          reason
        end
      end
      expect(response.parsed_body.fetch("decision")).to be_in(%w[allowed denied disabled])
    end
  end

  it "points a child-only moderator to the missing root assignment, then explains the grant" do
    sign_in(admin)
    specialists.add(member)
    check("category.edit", child_id: child.id)
    expect(response.parsed_body).to eq(
      "decision" => "denied",
      "reason" => "child_only",
      "management" => "category",
      "path" => "#{root.slug_url_without_id}/edit",
    )
    mods.add(member)
    check("category.edit", child_id: child.id)
    expect(response.parsed_body).to include("decision" => "allowed", "reason" => "both_assigned")
    check("category.edit", child_id: child.id, username: admin.username)
    expect(response.parsed_body).to include("decision" => "allowed", "reason" => "administrator")
    check("category.edit", child_id: child.id, username: outsider.username)
    expect(response.parsed_body).to include("decision" => "denied", "reason" => "root_hidden")
  end

  it "does not leak review content or accept another category's review" do
    sign_in(admin)
    item = Fabricate(:reviewable_flagged_post, category: child, topic: child_post.topic)
    check("review.decide", username: admin.username, child_id: child.id, target_id: item.id)
    expect(response.parsed_body).to eq(
      "decision" => "allowed",
      "management" => "category",
      "path" => "#{child.slug_url_without_id}/edit",
    )
    expect(item.reload).to be_pending
    check("review.decide", username: admin.username, target_id: item.id)
    expect(response.status).to eq(404)
  end

  it "explains dashboard access through membership, moderation or site staff" do
    sign_in(admin)
    check("community.view")
    expect(response.parsed_body).to include(
      "decision" => "allowed",
      "reason" => "member",
      "management" => "group",
    )
    check("community.view", username: admin.username)
    expect(response.parsed_body).to include("decision" => "allowed", "reason" => "staff")
    mods.add(outsider)
    check("community.view", username: outsider.username)
    expect(response.parsed_body).to include(
      "decision" => "allowed",
      "reason" => "root_assigned",
      "management" => "category",
    )
    mods.remove(outsider)
    check("community.view", username: outsider.username)
    expect(response.parsed_body).to include(
      "decision" => "denied",
      "reason" => "root_hidden",
      "management" => "category",
    )
  end

  it "points a moderator to the member group when the group is ineligible" do
    sign_in(admin)
    mods.add(member)
    members.update!(grant_trust_level: 2)
    %w[members.invite members.remove members.ban].each do |action|
      check(action)
      expect(response.parsed_body).to include(
        "decision" => "denied",
        "reason" => "dedicated_group_required",
        "management" => "group",
        "path" => "#{Discourse.base_path}/g/#{members.name}",
      )
    end
  end

  it "distinguishes a missing handout from a lack of access to the original" do
    sign_in(admin)
    check("handout.read", child_id: child.id, target_id: child_post.id)
    expect(response.parsed_body).to include(
      "decision" => "denied",
      "reason" => "no_handout",
      "management" => "post",
      "path" => "#{Discourse.base_path}/p/#{child_post.id}",
    )
    check("handout.read", child_id: child.id, target_id: child_post.id, username: outsider.username)
    expect(response.parsed_body).to include("decision" => "denied", "reason" => "root_hidden")
    expect(response.parsed_body["path"]).to eq("#{root.slug_url_without_id}/edit")
  end

  it "distinguishes review responsibility from being able to open the review page" do
    sign_in(admin)
    specialists.add(member)
    check("review.queue", child_id: child.id)
    expect(response.parsed_body).to include("decision" => "allowed", "reason" => "queue_only")
    check("review.queue", child_id: child.id, username: admin.username)
    expect(response.parsed_body).to include("decision" => "allowed", "reason" => "queue_access")
  end
end
