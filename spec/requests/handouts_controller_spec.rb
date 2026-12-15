# frozen_string_literal: true

RSpec.describe ZlbCommunity::HandoutsController do
  fab!(:user)
  fab!(:other, :user)
  fab!(:admin)
  fab!(:members, :group)
  fab!(:root, :category_with_definition)
  fab!(:restricted, :group)
  fab!(:child, :category)
  fab!(:topic) { Fabricate(:topic, category: child) }
  fab!(:source) { Fabricate(:post, topic: topic) }

  before do
    SiteSetting.zlb_community_enabled = true
    root.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = members.id
    root.set_permissions(members.id => :full, restricted.id => :full)
    root.save!
    ZlbCommunity::SyncCommunityGroup.on_category_changed(root)
    child.parent_category = root
    child.set_permissions(members.id => :full, restricted.id => :full)
    child.save!
    members.add(user)
    root.reload
    source.reload
  end

  describe "#show" do
    let(:path) { "/zlb-community/c/#{root.id}/handouts/#{source.id}" }
    let(:bytes) { "%PDF-1.4\nprivate sample" }

    before { ZlbCommunity::CommunityHandout.store!(root, source, "Sample.pdf", bytes) }

    it "serves the attachment privately to a member who can see the post" do
      sign_in(user)
      get path
      expect(response.status).to eq(200)
      expect(response.body).to eq(bytes)
      expect(response.media_type).to eq("application/pdf")
      expect(response.headers["Content-Disposition"]).to include("attachment", "Sample.pdf")
      expect(response.headers["Cache-Control"]).to include("private", "no-store")
    end

    it "keeps the document out of anonymous responses" do
      get path
      expect(response.status).to be_in([302, 403, 404])
      expect(response.body).not_to include(bytes)
    end

    it "rejects a signed-in nonmember with a direct link" do
      sign_in(other)
      get path
      expect(response.status).to be_in([403, 404])
      expect(response.body).not_to include(bytes)
    end

    it "checks group membership again after removal" do
      sign_in(user)
      get path
      expect(response.status).to eq(200)
      members.remove(user)
      get path
      expect(response.status).to be_in([403, 404])
      expect(response.body).not_to include(bytes)
    end

    it "requires permission for the subcategory too" do
      child.set_permissions(restricted.id => :full)
      child.save!
      sign_in(user)
      get path
      expect(response.status).to eq(404)
      expect(response.body).not_to include(bytes)
    end

    it "stops serving the file if the topic moves to another community" do
      topic.update!(category: Fabricate(:category))
      sign_in(admin)
      get path
      expect(response.status).to eq(404)
    end

    it "keeps the original download private when its child becomes a separate community" do
      child.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = restricted.id
      child.save!
      ZlbCommunity::SyncCommunityGroup.on_category_changed(child)
      sign_in(admin)
      get path
      expect(response.status).to eq(404)
      expect(response.body).not_to include(bytes)
    end

    it "removes access when the post is hidden" do
      source.update!(hidden: true)
      sign_in(user)
      get path
      expect(response.status).to eq(404)
    end

    it "returns the DOCX to an administrator with its download name" do
      ZlbCommunity::CommunityHandout.store!(root, source, "Plan.docx", "PK\x03\x04plan")
      sign_in(admin)
      get path
      expect(response.status).to eq(200)
      expect(response.media_type).to eq(
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
      )
      expect(response.body).to eq("PK\x03\x04plan")
      expect(response.headers["Content-Disposition"]).to include("Plan.docx")
    end
  end
end
