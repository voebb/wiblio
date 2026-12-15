# frozen_string_literal: true

RSpec.shared_context "with separately moderated communities" do
  fab!(:admin)
  fab!(:moderator)
  fab!(:member, :active_user)
  fab!(:outsider, :active_user)
  fab!(:members, :group)
  fab!(:mods, :group)
  fab!(:specialists, :group)
  fab!(:root, :category_with_definition)
  fab!(:other, :category_with_definition)
  fab!(:other_members, :group)
  fab!(:child, :category)
  let(:url) { "/zlb-community/c/#{root.id}" }
  let(:child_post) { Fabricate(:post, topic: Fabricate(:topic, category: child)) }

  def link_community(category, group, extra = {})
    category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = group.id
    category.set_permissions(extra.merge(group.id => :full))
    category.save!
    ZlbCommunity::SyncCommunityGroup.on_category_changed(category)
    category.reload
  end

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.enable_category_group_moderation = true
    link_community(root, members, mods.id => :full, specialists.id => :full)
    link_community(other, other_members)
    child.parent_category = root
    child.set_permissions(members.id => :full, mods.id => :full, specialists.id => :full)
    child.save!
    CategoryModerationGroup.create!(group: mods, category: root)
    CategoryModerationGroup.create!(group: specialists, category: child)
    members.add(member)
  end
end
