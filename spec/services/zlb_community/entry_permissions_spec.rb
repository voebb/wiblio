# frozen_string_literal: true

require_relative "../../support/community_access_cases"

RSpec.describe ZlbCommunity::Permissions do
  include_context "with separately moderated communities"

  before { SiteSetting.zlb_community_creation_allowed_groups = mods.id.to_s }

  def rights(user)
    described_class.new(Guardian.new(user))
  end

  it "keeps the creation form separate from local responsibility and the moderation prerequisite" do
    specialists.add(member)
    expect(rights(member).allowed?("community.create", target: member)).to eq(false)
    expect(rights(admin).allowed?("community.create", target: admin)).to eq(true)
    expect(rights(moderator).allowed?("community.create", target: moderator)).to eq(false)
    expect(rights(member).allowed?("community.create", target: admin)).to eq(false)
    expect(rights(admin).allowed?("community.create", target: member)).to eq(false)
    expect(rights(nil).allowed?("community.create", target: admin)).to eq(false)
    mods.add(member)
    SiteSetting.enable_category_group_moderation = false
    expect(rights(member.reload).allowed?("community.create", target: member)).to eq(true)
    expect(member.can_create_zlb_community?).to eq(true)
    expect {
      ZlbCommunity::ProvisionCommunity.preview(name: "Winterferien", user: member)
    }.to raise_error(ZlbCommunity::ProvisionCommunity::ModerationDisabled)
  end

  it "uses a visible membership before a moderated community and keeps staff on the forum" do
    mods.add(outsider)
    # Simulate the interval before ownership reconciliation adds the membership.
    members.group_users.where(user: outsider).delete_all
    expect(rights(outsider).default_category).to eq(root)
    expect(rights(outsider).allowed?("community.default", target: outsider)).to eq(true)
    expect(rights(member).allowed?("community.default", target: outsider)).to eq(false)
    other_members.add(outsider)
    expect(outsider.reload.default_community_category).to eq(other)
    expect(rights(outsider).default_category).to eq(other)
    other_members.add(admin)
    members.add(moderator)
    expect(rights(admin).default_category).to be_nil
    expect(rights(moderator).default_category).to be_nil
    expect(rights(nil).default_category).to be_nil
    other_members.remove(outsider)
    SiteSetting.enable_category_group_moderation = false
    expect(outsider.reload.default_community_category).to be_nil
  end

  it "ignores a community with an inaccessible category even when its group still matches" do
    other_members.add(member)
    child.set_permissions(mods.id => :full)
    child.save!
    root.set_permissions(mods.id => :full)
    root.save!
    expect(rights(member.reload).default_category).to eq(other)
  end

  it "denies default entry and creation for inactive, suspended and disabled accounts" do
    mods.add(member)
    member.update!(active: false)
    expect(member.reload.default_community_category).to be_nil
    expect(member.can_create_zlb_community?).to eq(false)
    member.update!(active: true, suspended_till: 1.day.from_now)
    expect(member.reload.default_community_category).to be_nil
    expect(member.can_create_zlb_community?).to eq(false)
    member.update!(suspended_till: nil)
    SiteSetting.zlb_community_enabled = false
    expect(member.reload.default_community_category).to be_nil
    expect(member.can_create_zlb_community?).to eq(false)
  end

  it "rejects a stale creator after waiting for the name lock without creating any data" do
    mods.add(member)
    provision = ZlbCommunity::ProvisionCommunity.new(name: "Winterferien", user: member.reload)
    expect(provision.preview[:ready]).to eq(true)
    allow(DistributedMutex).to receive(:synchronize).and_call_original
    allow(DistributedMutex).to receive(:synchronize).with(
      /^zlb_community_provision_/,
    ).and_wrap_original do |original, *args, &block|
      original.call(*args) do
        mods.remove(User.find(member.id))
        block.call
      end
    end
    counts = [Group.count, Category.count, Topic.count]
    expect { provision.call }.to raise_error(Discourse::InvalidAccess)
    expect([Group.count, Category.count, Topic.count]).to eq(counts)
  end

  it "rechecks moderation after preview before creating groups" do
    provision = ZlbCommunity::ProvisionCommunity.new(name: "Winterferien", user: admin)
    expect(provision.preview[:ready]).to eq(true)
    SiteSetting.enable_category_group_moderation = false
    expect {
      expect { provision.call }.to raise_error(ZlbCommunity::ProvisionCommunity::ModerationDisabled)
    }.not_to change(Group, :count)
  end
end
