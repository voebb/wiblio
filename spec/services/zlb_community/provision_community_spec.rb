# frozen_string_literal: true

RSpec.describe ZlbCommunity::ProvisionCommunity do
  fab!(:managers, :group)
  fab!(:manager, :user)
  fab!(:reader, :user)

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.enable_category_group_moderation = true
    SiteSetting.zlb_community_creation_allowed_groups = managers.id.to_s
    managers.add(manager)
  end

  it "previews the normalized name, private section access and actual seeded topics without writing" do
    expect do
      @plan = described_class.preview(name: "  Lesekreis  am Meer  ", user: manager)
    end.not_to change {
      [
        Category.count,
        CategoryGroup.count,
        CategoryModerationGroup.count,
        ZlbCommunity::CategoryCommunityGroup.count,
        Group.count,
        GroupUser.count,
        Topic.count,
        Post.count,
      ]
    }

    expect(@plan).to include(name: "Lesekreis am Meer", ready: true)
    expect(@plan.fetch(:sections).pluck(:moderation_only)).to eq([false, false, false, true])
    expect(@plan.fetch(:sections).pluck(:read_restricted)).to eq([true] * 4)

    community = described_class.call(name: @plan.fetch(:name), user: manager)
    expect(community.community_group.name).to eq(@plan.fetch(:member_group_name))
    moderation_group = community.moderating_groups.sole
    expect(moderation_group.name).to eq(@plan.fetch(:moderation_group_name))
    @plan
      .fetch(:sections)
      .each do |section|
        category = community.subcategories.find_by!(name: section.fetch(:name))
        expect(category.read_restricted).to eq(section.fetch(:read_restricted))
        expect(category.topics.find_by(title: section.fetch(:starter_topic_title))).to be_present
        expected_groups = [moderation_group.id]
        expected_groups << community.community_group.id if !section.fetch(:moderation_only)
        expect(category.groups.ids).to match_array(expected_groups)
      end
  end

  it "rejects ineligible actors before exposing availability in both entry points" do
    %i[call preview].each do |method|
      [reader, nil].each do |actor|
        expect { described_class.public_send(method, name: "!", user: actor) }.to raise_error(
          Discourse::InvalidAccess,
        )
      end
    end
  end

  it "checks the feature and native category moderation in both entry points" do
    SiteSetting.zlb_community_enabled = false
    %i[call preview].each do |method|
      expect {
        described_class.public_send(method, name: "Lesekreis", user: manager)
      }.to raise_error(Discourse::InvalidAccess)
    end
    SiteSetting.zlb_community_enabled = true
    SiteSetting.enable_category_group_moderation = false
    %i[call preview].each do |method|
      expect {
        described_class.public_send(method, name: "Lesekreis", user: manager)
      }.to raise_error(described_class::ModerationDisabled)
    end
  end

  it "refuses invalid and occupied names in both entry points" do
    described_class.call(name: "Lesekreis", user: manager)
    %i[call preview].each do |method|
      expect {
        described_class.public_send(method, name: "  lesekreis ", user: manager)
      }.to raise_error(described_class::NameTaken)
      expect { described_class.public_send(method, name: "---", user: manager) }.to raise_error(
        described_class::InvalidName,
      )
    end
  end
end
