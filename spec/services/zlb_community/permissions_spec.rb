# frozen_string_literal: true

require_relative "../../support/community_access_cases"

RSpec.describe ZlbCommunity::Permissions do
  include_context "with separately moderated communities"

  def permissions_for(user)
    described_class.new(Guardian.new(user))
  end

  def expect_root_permissions(user, view:, manage:)
    permission = permissions_for(user)
    expect(permission.for_target(%w[community.view community.manage], target: root)).to eq(
      "community.view" => view,
      "community.manage" => manage,
    )
    expect(permission.allowed?("category.edit", target: root, root: root)).to eq(manage)
  end

  it "does not grant private community access to anonymous users or outsiders" do
    expect_root_permissions(nil, view: false, manage: false)
    expect_root_permissions(outsider, view: false, manage: false)
  end

  it "keeps regular members, group owners and TL4 members out of management" do
    expect_root_permissions(member, view: true, manage: false)
    members.add_owner(member)
    expect_root_permissions(member.reload, view: true, manage: false)
    member.update!(trust_level: TrustLevel[4])
    expect_root_permissions(member, view: true, manage: false)
  end

  it "distinguishes site moderation from administration" do
    members.add(moderator)
    expect_root_permissions(moderator, view: true, manage: false)
    expect_root_permissions(admin, view: true, manage: true)
  end

  it "keeps local post permissions separate from management of the community and its children" do
    specialists.add(member)
    expect_root_permissions(member, view: true, manage: false)
    permissions = permissions_for(member)
    expect(permissions.allowed?("category.edit", target: child, root: root)).to eq(false)
    expect(permissions.allowed?("post.moderate_local", target: child_post)).to eq(true)
    expect(permissions.post_root(child_post)).to eq(root)
    expect(permissions.post_root(root.topic.first_post)).to be_nil
    expect(permissions_for(outsider).post_root(child_post)).to be_nil
  end

  it "requires moderation at both levels to edit a child" do
    mods.add(member)
    expect_root_permissions(member, view: true, manage: true)
    expect(permissions_for(member).allowed?("category.edit", target: child, root: root)).to eq(
      false,
    )
    expect(permissions_for(member).post_root(child_post)).to be_nil
    specialists.add(member)
    expect(
      permissions_for(member.reload).allowed?("category.edit", target: child, root: root),
    ).to eq(true)
  end

  it "rejects other communities, unrelated or independently linked children even for admins" do
    permissions = permissions_for(admin)
    expect(permissions.allowed?("category.edit", target: other, root: root)).to eq(false)
    expect(permissions.allowed?("category.edit", target: child, root: other)).to eq(false)
    expect(permissions.allowed?("community.manage", target: child)).to eq(false)
    expect(permissions.allowed?("category.edit", target: child, root: root)).to eq(true)
    link_community(child, specialists)
    expect(permissions.allowed?("category.edit", target: child.reload, root: root)).to eq(false)
  end

  it "denies unknown actions and wrong or missing targets and returns only requested decisions" do
    permissions = permissions_for(admin)
    expect(permissions.allowed?("unknown", target: root)).to eq(false)
    expect(permissions.allowed?("community.manage", target: nil)).to eq(false)
    expect(permissions.allowed?("community.view", target: Category.new)).to eq(false)
    expect(permissions.allowed?("category.edit", target: child)).to eq(false)
    expect(permissions.allowed?("category.edit", target: child, root: child_post)).to eq(false)
    expect(permissions.allowed?("community.manage", target: root, root: other)).to eq(false)
    expect(permissions.allowed?("post.moderate_local", target: root)).to eq(false)
    expect(
      permissions.for_target(%w[community.view post.moderate_local unknown], target: root),
    ).to eq("community.view" => true)
  end

  it "does not keep granting access when the plugin is disabled" do
    permissions = permissions_for(admin)
    expect(permissions.post_root(child_post)).to eq(root)
    SiteSetting.zlb_community_enabled = false
    expect_root_permissions(admin, view: false, manage: false)
    expect(permissions.allowed?("category.edit", target: child, root: root)).to eq(false)
    expect(permissions.post_root(child_post)).to be_nil
  end

  it "prevents accidental rule replacement and verifies every registered check" do
    registry = ZlbCommunity::PermissionRegistry
    rules = registry::RULES.values
    expect { registry.build([rules.first, rules.first]) }.to raise_error(ArgumentError)
    expect(registry::RULES).to be_frozen
    rules.each do |rule|
      expect(rule).to be_frozen
      expect(described_class.private_method_defined?(rule.check)).to eq(true)
    end
  end
end
