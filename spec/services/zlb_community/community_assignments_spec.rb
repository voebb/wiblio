# frozen_string_literal: true

RSpec.describe ZlbCommunity::CommunityAssignments,
               if: defined?(DiscourseAssign::McpTopicAssignments) do
  fab!(:member, :user)
  fab!(:other, :user)
  fab!(:member_group, :group)
  fab!(:moderator_group, :group)

  def create_category(permissions, parent: nil)
    Fabricate
      .build(:category, parent_category: parent, user: member)
      .tap do |category|
        category.set_permissions(permissions)
        category.save!
      end
  end

  let!(:root) { create_category({ member_group.id => :full, moderator_group.id => :full }) }
  let!(:child) { create_category({ member_group.id => :full }, parent: root) }
  let!(:private_child) { create_category({ moderator_group.id => :full }, parent: root) }

  before do
    SiteSetting.zlb_community_enabled = true
    member_group.add(member)
    ZlbCommunity::CategoryCommunityGroup.create!(category: root, group: member_group)
    SiteSetting.assign_enabled = true
    SiteSetting.assigns_public = true
  end

  def list(**params)
    described_class.list(guardian: Guardian.new(member), category_id: root.id, **params)
  end

  it "returns minimal direct and visible post assignments for the root and accessible children" do
    SiteSetting.enable_assign_status = true
    topic = Fabricate(:topic, category: root)
    post = Fabricate(:post, topic:)
    child_topic = Fabricate(:topic, category: child)
    Fabricate(:topic_assignment, topic:, assigned_to: other, note: "internal note")
    Fabricate(:post_assignment, post:, assigned_to: member_group)
    Fabricate(:topic_assignment, topic: child_topic, assigned_to: member)
    status = Assignment.default_status

    expect(list).to eq(
      category_id: root.id,
      topics: [
        {
          topic_id: topic.id,
          category_id: root.id,
          title: topic.title,
          url: topic.url,
          assignments: [
            { assignee_type: "user", assignee_label: other.username, post_number: nil, status: },
            {
              assignee_type: "group",
              assignee_label: member_group.name,
              post_number: post.post_number,
              status:,
            },
          ],
        },
        {
          topic_id: child_topic.id,
          category_id: child.id,
          title: child_topic.title,
          url: child_topic.url,
          assignments: [
            { assignee_type: "user", assignee_label: member.username, post_number: nil, status: },
          ],
        },
      ],
      next_after_topic_id: nil,
    )
  end

  it "uses only discoverable topics with visible active assignments for rows and paging" do
    SiteSetting.whispers_allowed_groups = Group::AUTO_GROUPS[:staff].to_s
    first = Fabricate(:topic, category: root)
    Fabricate(:topic_assignment, topic: first)
    hidden = Fabricate(:topic, category: private_child)
    unlisted = Fabricate(:topic, category: root, visible: false, user: other)
    discarded = Fabricate(:topic, category: root, deleted_at: Time.zone.now)
    pm = Fabricate(:private_message_topic, category: root)
    [hidden, unlisted, discarded, pm].each { |topic| Fabricate(:topic_assignment, topic:) }
    inactive = Fabricate(:topic, category: root)
    Fabricate(:topic_assignment, topic: inactive, active: false)
    whisper =
      Fabricate(:post, topic: Fabricate(:topic, category: root), post_type: Post.types[:whisper])
    Fabricate(:post_assignment, post: whisper)
    second = Fabricate(:topic, category: child)
    Fabricate(:topic_assignment, topic: second)

    page = list(limit: 1)
    expect(page[:topics].pluck(:topic_id)).to eq([first.id])
    expect(page[:next_after_topic_id]).to eq(first.id)
    next_page = list(limit: 1, after_topic_id: first.id)
    expect(next_page[:topics].pluck(:topic_id)).to eq([second.id])
    expect(next_page[:next_after_topic_id]).to be_nil
  end

  it "enforces community eligibility and Assign visibility independently" do
    topic = Fabricate(:topic, category: root)
    Fabricate(:topic_assignment, topic:, assigned_to: member)
    expect do
      described_class.list(guardian: Guardian.new(other), category_id: root.id)
    end.to raise_error(Discourse::NotFound)

    SiteSetting.assigns_public = false
    expect(list).to include(topics: [], next_after_topic_id: nil)

    root.custom_fields[
      DiscourseAssign::AssignmentPermissions::CATEGORY_ADDITIONAL_ASSIGN_ALLOWED_GROUPS
    ] = member_group.id.to_s
    root.save_custom_fields
    expect(list[:topics].pluck(:topic_id)).to eq([topic.id])
  end
end
