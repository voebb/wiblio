# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe ZlbCommunity::CommunityPostsController do
  include_context "with separately moderated communities"

  fab!(:manager, :active_user)
  fab!(:topic) { Fabricate(:topic, category: root, user: member) }
  fab!(:opening) { Fabricate(:post, topic:, user: member) }
  fab!(:reply) { Fabricate(:post, topic:, user: member) }

  before do
    mods.add(manager)
    sign_in(manager)
  end

  def moderate(target, operation)
    post "/zlb-community/posts/#{target.id}/moderation.json",
         params: {
           topic_id: target.topic_id,
           operation:,
         },
         as: :json
  end

  describe "#update" do
    it "hides and restores a reply, recording both actions with the moderator" do
      moderate(reply, "hide")
      expect(response.status).to eq(200)
      expect(reply.reload).to be_hidden
      expect(topic.reload).to be_visible
      expect(manager.guardian.can_see_hidden_post?(reply)).to be(true)
      expect(outsider.guardian.can_see_hidden_post?(reply)).to be(false)
      moderate(reply, "unhide")
      expect(response.status).to eq(200)
      expect(reply.reload).not_to be_hidden
      get "/zlb-community/posts/#{reply.id}/moderation.json", params: { topic_id: topic.id }
      expect(response.parsed_body.fetch("events").pluck("operation", "actor")).to eq(
        [["unhide", manager.username], ["hide", manager.username]],
      )
    end

    it "restores the listing after hiding the first post" do
      moderate(opening, "hide")
      expect(response.status).to eq(200)
      expect(topic.reload).not_to be_visible
      moderate(opening, "unhide")
      expect(response.status).to eq(200)
      expect(topic.reload).to be_visible
    end

    it "keeps independently unlisted topics out of the list" do
      topic.update!(visible: false)
      moderate(opening, "hide")
      expect(response.status).to eq(403)
      expect(opening.reload).not_to be_hidden
    end

    it "requires a review decision when a flag is pending" do
      Fabricate(:reviewable_flagged_post, category: root, topic:, target: reply)
      moderate(reply, "hide")
      expect(response.status).to eq(403)
      expect(reply.reload).not_to be_hidden
    end

    it "rejects a repeated request without toggling the post back" do
      moderate(reply, "hide")
      moderate(reply, "hide")
      expect(response.status).to eq(403)
      expect(reply.reload).to be_hidden
    end

    it "rejects changes from regular members" do
      sign_in(member)
      moderate(reply, "hide")
      expect(response.status).to eq(403)
      expect(reply.reload).not_to be_hidden
    end

    it "honors separate moderation of a readable child category" do
      moderate(child_post, "hide")
      expect(response.status).to eq(403)
      child_post.update!(hidden: true)
      expect(manager.guardian.can_see_hidden_post?(child_post)).to be(false)
      moderate(child_post, "unhide")
      expect(response.status).to eq(403)
      expect(child_post.reload).to be_hidden
    end
  end
end
