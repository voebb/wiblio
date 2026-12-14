# frozen_string_literal: true

RSpec.describe GroupsController do
  fab!(:owner, :user)
  fab!(:member, :user)
  fab!(:manager, :user)
  fab!(:outsider, :user)
  fab!(:members) do
    Fabricate(
      :group,
      visibility_level: Group.visibility_levels[:members],
      members_visibility_level: Group.visibility_levels[:members],
    )
  end
  fab!(:mods, :group)
  fab!(:root, :category)
  let(:path) { "/groups/#{members.name}" }

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.enable_category_group_moderation = true
    root.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = members.id
    root.set_permissions(members.id => :full, mods.id => :full)
    root.save!
    ZlbCommunity::SyncCommunityGroup.on_category_changed(root)
    CategoryModerationGroup.create!(group: mods, category: root)
    members.add_owner(owner)
    members.add(member)
    mods.add(manager)
  end

  def expect_roster(viewer, owners: [owner, manager])
    sign_in(viewer)
    get "#{path}.json"
    expect(response.status).to eq(200)
    group = response.parsed_body.fetch("group")
    expect(group.fetch("can_see_members")).to be(true)
    expect(group.fetch("is_group_owner_display")).to eq(owners.include?(viewer))
    get "#{path}/members.json"
    expect(response.status).to eq(200)
    expect(response.parsed_body.fetch("owners").pluck("username")).to match_array(
      owners.pluck(:username),
    )
    expect(response.parsed_body.fetch("members").pluck("username")).to match_array(
      [*owners, member].pluck(:username),
    )
  end

  it "gives the category moderator real ownership of the member group only" do
    expect_roster(manager)
    guardian = Guardian.new(manager)
    expect(guardian.can_edit_group?(members)).to be(true)
    expect(guardian.can_edit_group?(mods)).to be_falsey
    expect(guardian.can_admin_group?(members)).to be_falsey
    expect(manager).not_to be_staff
    get "#{path}/members.json", params: { requesters: true }
    expect(response.status).to eq(200)
  end

  it "keeps the directory available to owners" do
    expect_roster(owner)
  end

  it "keeps the directory available to members" do
    expect_roster(member)
  end

  it "does not grant access to outsiders or moderators of another community" do
    group = Fabricate(:group)
    group.add(outsider)
    CategoryModerationGroup.create!(group: group, category: Fabricate(:category))
    sign_in(outsider)
    get "#{path}.json"
    expect(response.status).to eq(404)
    get "#{path}/members.json"
    expect(response.status).to eq(404)
  end

  it "revokes delegated visibility when category moderation is removed" do
    sign_in(manager)
    mods.remove(manager)
    get "#{path}.json"
    expect(response.status).to eq(404)
    get "#{path}/members.json"
    expect(response.status).to eq(404)
  end

  it "disables delegated visibility when category moderation is off" do
    SiteSetting.enable_category_group_moderation = false
    sign_in(manager)
    get "#{path}.json"
    expect(response.status).to eq(404)
    get "/zlb-community/c/#{root.id}/dashboard.json"
    expect(response.status).to eq(403)
    expect_roster(member, owners: [owner])
  end

  it "denies directory access when a moderator cannot see the category" do
    root.set_permissions(members.id => :full)
    root.save!
    sign_in(manager)
    get "#{path}/members.json"
    expect(response.status).to eq(404)
  end

  it "keeps the member group name on the dashboard for the sidebar route" do
    sign_in(manager)
    get "/zlb-community/c/#{root.id}/dashboard.json"
    expect(response.status).to eq(200)
    expect(response.parsed_body.fetch("community").fetch("group_name")).to eq(members.name)
  end
end
