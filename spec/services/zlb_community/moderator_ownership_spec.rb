# frozen_string_literal: true

RSpec.describe ZlbCommunity::ModeratorOwnership do
  fab!(:user)
  fab!(:member, :user)
  fab!(:owner, :user)
  fab!(:members, :group)
  fab!(:mods, :group)
  fab!(:root, :category)

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.enable_category_group_moderation = true
    root.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = members.id
    root.set_permissions(members.id => :full, mods.id => :full)
    root.save!
    ZlbCommunity::SyncCommunityGroup.on_category_changed(root)
    CategoryModerationGroup.create!(group: mods, category: root)
  end

  def owners(group = members)
    group.group_users.where(owner: true).pluck(:user_id)
  end

  it "restores exactly the original memberships after a bulk role change" do
    members.add(member)
    members.add_owner(owner)
    ids = [user.id, member.id, owner.id]
    mods.bulk_add(ids)
    expect(owners).to match_array(ids)
    expect(owners(mods)).to be_empty
    described_class.sync_all!
    mods.bulk_remove(ids)
    expect(owners).to eq([owner.id])
    expect(members.group_users.pluck(:user_id)).to contain_exactly(member.id, owner.id)
  end

  it "tracks direct GroupUser changes as well as additions through GroupManager" do
    mods.add_owner(user)
    expect(owners).to eq([user.id])
    mods.group_users.find_by!(user: user).destroy!
    expect(members.group_users).to be_empty
  end

  it "keeps ownership until the last moderation assignment disappears" do
    other = Fabricate(:group)
    root.set_permissions(members.id => :full, mods.id => :full, other.id => :full)
    root.save!
    other.add(user)
    assignment = CategoryModerationGroup.create!(group: other, category: root)
    expect(owners).to eq([user.id])
    mods.add(user)
    mods.remove(user)
    expect(owners).to eq([user.id])
    assignment.destroy!
    expect(owners).to be_empty
  end

  it "follows the Discourse category editor when it replaces moderator groups" do
    replacement = Fabricate(:group)
    replacement.add(member)
    mods.add(user)
    root.set_permissions(members.id => :full, mods.id => :full, replacement.id => :full)
    root.save!
    root.update!(moderating_group_ids: [replacement.id])
    expect(owners).to eq([member.id])
    root.update!(moderating_group_ids: [])
    expect(members.group_users).to be_empty
  end

  it "backfills existing assignments without duplicating history" do
    mods.add(user)
    members.group_users.where(user: user).delete_all
    PluginStore.remove(described_class::STORE, members.id.to_s)
    expect { described_class.sync_all! }.to change { owners }.from([]).to([user.id])
    expect { described_class.sync_all! }.not_to change(GroupHistory, :count)
    mods.remove(user)
    expect(members.group_users).to be_empty
  end

  it "does not undo a subsequent independent membership with a new row" do
    mods.add(user)
    members.group_users.where(user: user).delete_all
    members.add_owner(user)
    mods.remove(user)
    expect(owners).to eq([user.id])
  end

  it "does not promote moderators of a child or an unrelated category" do
    other = Fabricate(:group)
    child = Fabricate.build(:category, parent_category: root, user: Discourse.system_user)
    child.set_permissions(mods.id => :full)
    child.save!
    CategoryModerationGroup.create!(group: other, category: child)
    CategoryModerationGroup.create!(group: other, category: Fabricate(:category))
    other.add(user)
    expect(owners).to be_empty
  end

  it "revokes derived ownership on unlink and resyncs on relink" do
    mods.add(user)
    link = ZlbCommunity::CategoryCommunityGroup.find_by!(category: root)
    link.destroy!
    expect(members.group_users).to be_empty
    ZlbCommunity::SyncCommunityGroup.on_category_changed(root)
    expect(owners).to eq([user.id])
  end

  it "removes derived access when disabling Wiblio and restores it on enable" do
    mods.add(user)
    SiteSetting.zlb_community_enabled = false
    expect(members.group_users).to be_empty
    SiteSetting.zlb_community_enabled = true
    expect(owners).to eq([user.id])
  end

  it "does not delegate ownership of groups granting access to unrelated categories" do
    mods.add(user)
    other = Fabricate(:category)
    other.set_permissions(members.id => :full)
    other.save!
    expect(owners).to be_empty
    other.destroy!
    expect(owners).to eq([user.id])
  end

  it "withdraws the grant if the member group starts conferring trust" do
    mods.add(user)
    members.update!(grant_trust_level: 2)
    expect(owners).to be_empty
  end

  it "allows account deletion without leaving an orphaned ownership grant" do
    mods.add(user)
    UserDestroyer.new(Discourse.system_user).destroy(user)
    expect(members.group_users).to be_empty
    expect(PluginStore.get(described_class::STORE, members.id.to_s)).to be_nil
  end

  it "requires removing the moderation role first, including on the Discourse owner API" do
    mods.add(user)
    admin = Fabricate(:admin)
    expect { members.remove(user) }.to raise_error(Discourse::InvalidAccess)
    expect { GroupOwnerManager.remove(admin.guardian, members, user_id: user.id) }.to raise_error(
      Discourse::InvalidAccess,
    )
    expect(owners).to eq([user.id])
    mods.remove(user)
    expect(owners).to be_empty
  end
end
