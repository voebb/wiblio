# frozen_string_literal: true

require_relative "../../support/community_access_cases"

RSpec.describe ZlbCommunity::Permissions, "#allowed?" do
  include_context "with separately moderated communities"

  it "distinguishes queue responsibility from opening the Discourse review page" do
    specialists.add(member)
    permissions = described_class.new(Guardian.new(member))
    expect(permissions.allowed?("review.queue", target: child, root: root)).to eq(true)
    expect(permissions.allowed?("review.queue", target: root, root: root)).to eq(false)
    expect(permissions.allowed?("review.queue", target: child, root: other)).to eq(false)
    SiteSetting.reviewable_claiming = "disabled"
    expect(permissions.allowed?("review.claim", target: child_post.topic, root: root)).to eq(false)
    SiteSetting.reviewable_claiming = "optional"
    expect(permissions.allowed?("review.claim", target: child_post.topic, root: root)).to eq(true)
    SiteSetting.zlb_community_enabled = false
    expect(permissions.allowed?("review.queue", target: child, root: root)).to eq(false)
  end

  it "does not rely on an earlier role when claiming a case" do
    SiteSetting.reviewable_claiming = "optional"
    specialists.add(member)
    item = Fabricate(:reviewable_flagged_post, category: child, topic: child_post.topic)
    queue = ZlbCommunity::CommunityReviewQueue.new(Guardian.new(member), root.id)
    specialists.remove(member)
    expect { queue.set_claim(reviewable_id: item.id, claimed: true) }.to raise_error(
      ZlbCommunity::CommunityReviewQueue::TargetUnavailable,
    )
    expect(ReviewableClaimedTopic.exists?(topic_id: item.topic_id)).to eq(false)
  end

  it "denies assignment when the optional Assign integration is missing" do
    hide_const("DiscourseAssign::McpTopicAssignments")
    permissions = described_class.new(Guardian.new(admin))
    expect(permissions.allowed?("assignments.list", target: root)).to eq(false)
    expect(permissions.allowed?("assignments.change_post", target: child_post, root: root)).to eq(
      false,
    )
    expect do
      ZlbCommunity::ChangeCommunityAssignment.new(Guardian.new(admin)).call(
        category_id: root.id,
        topic_id: child_post.topic_id,
        expected_assignee: nil,
        assignee: nil,
      )
    end.to raise_error(Discourse::NotFound)
  end

  it "rejects a decision with an old version before invoking the native action" do
    item = Fabricate(:reviewable_queued_post_topic, category: root)
    queue = ZlbCommunity::CommunityReviewQueue.new(Guardian.new(admin), root.id)
    expect do
      queue.with_reviewable(item.id, "approve_post", expected_version: item.version + 1) do
        raise "a stale decision reached the action"
      end
    end.to raise_error(ZlbCommunity::CommunityReviewQueue::Conflict)
    expect(item.reload).to be_pending
  end

  it "continues to protect an existing foreign claim after manual claiming is turned off" do
    SiteSetting.reviewable_claiming = "optional"
    item = Fabricate(:reviewable_flagged_post, category: child, topic: child_post.topic)
    claim = ReviewableClaimedTopic.create!(topic: child_post.topic, user: member)
    SiteSetting.reviewable_claiming = "disabled"
    queue = ZlbCommunity::CommunityReviewQueue.new(Guardian.new(admin), root.id)
    entry = queue.list(limit: 1, offset: 0)[:reviewables].first
    expect(entry[:action_ids]).to be_empty
    expect(entry[:claim]).to be_nil
    expect do
      queue.with_reviewable(item.id, "ignore_and_do_nothing", expected_version: item.version) do
        raise "A foreign claim reached the action"
      end
    end.to raise_error(ZlbCommunity::CommunityReviewQueue::ActionUnavailable)
    expect(claim.reload.user_id).to eq(member.id)
  end

  it "protects a foreign automatic claim when manual claiming is disabled" do
    SiteSetting.reviewable_claiming = "disabled"
    item = Fabricate(:reviewable_flagged_post, category: child, topic: child_post.topic)
    ReviewableClaimedTopic.create!(topic: child_post.topic, user: member, automatic: true)
    queue = ZlbCommunity::CommunityReviewQueue.new(Guardian.new(admin), root.id)
    expect(queue.list(limit: 1, offset: 0)[:reviewables].first[:action_ids]).to be_empty
    expect do
      queue.with_reviewable(item.id, "ignore_and_do_nothing", expected_version: item.version) do
        raise "a foreign claim reached the action"
      end
    end.to raise_error(ZlbCommunity::CommunityReviewQueue::ActionUnavailable)
    expect(item.reload).to be_pending
  end

  it "keeps assignments of a separately linked child inside that community",
     if: defined?(DiscourseAssign::McpTopicAssignments) do
    SiteSetting.assign_enabled = true
    link_community(child, specialists)
    assignment = Fabricate(:topic_assignment, topic: child_post.topic)
    actor = Guardian.new(admin)
    expect(
      ZlbCommunity::CommunityAssignments.list(guardian: actor, category_id: root.id)[:topics],
    ).to be_empty
    expect(
      described_class.new(actor).allowed?(
        "assignments.change_topic",
        target: child_post.topic,
        root: root,
      ),
    ).to eq(false)
    expect(
      described_class.new(actor).allowed?(
        "assignments.change_topic",
        target: child_post.topic,
        root: child,
      ),
    ).to eq(true)
    expect do
      ZlbCommunity::ChangeCommunityAssignment.new(actor).call(
        category_id: root.id,
        topic_id: child_post.topic_id,
        expected_assignee: nil,
        assignee: nil,
      )
    end.to raise_error(Discourse::NotFound)
    expect(assignment.reload).to be_active
  end

  it "does not advertise writes for a suspended moderator with assignment access",
     if: defined?(DiscourseAssign::McpTopicAssignments) do
    SiteSetting.assign_enabled = true
    SiteSetting.assign_allowed_on_groups = specialists.id.to_s
    specialists.add(member)
    SiteSetting.reviewable_claiming = "optional"
    member.update_columns(suspended_till: 1.day.from_now)
    permissions = described_class.new(Guardian.new(member.reload))
    expect(permissions.allowed?("assignments.change_post", target: child_post, root: root)).to eq(
      false,
    )
    expect(permissions.allowed?("review.claim", target: child_post.topic, root: root)).to eq(false)
  end

  it "rechecks the assignment group even if Guardian cached the earlier grant",
     if: defined?(DiscourseAssign::McpTopicAssignments) do
    SiteSetting.assign_enabled = true
    assigners = Fabricate(:group)
    assigners.add(member)
    SiteSetting.assign_allowed_on_groups = assigners.id.to_s
    guardian = Guardian.new(member)
    expect(guardian.can_assign?(child_post.topic)).to eq(true)
    assigners.remove(member)
    expect do
      ZlbCommunity::ChangeCommunityAssignment.new(guardian).call(
        category_id: root.id,
        topic_id: child_post.topic_id,
        expected_assignee: nil,
        assignee: nil,
      )
    end.to raise_error(Discourse::InvalidAccess)
  end
end
