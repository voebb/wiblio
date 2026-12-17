# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe ZlbCommunity::EmojisController do
  include_context "with separately moderated communities"

  fab!(:manager, :active_user)
  let(:path) { "#{url}/emojis" }
  let(:other_path) { "/zlb-community/c/#{other.id}/emojis" }
  let(:png) { Base64.strict_encode64(Vips::Image.black(48, 48, bands: 4).pngsave_buffer) }

  before do
    require "vips"
    SiteSetting.enable_emoji = true
    mods.add(manager)
    sign_in(manager)
  end

  def upload(target = path, name: "leseeule", image: png)
    post "#{target}.json", params: { name:, image_secret: image }, as: :json
  end

  describe "#create" do
    it "lets a root moderator create a local emoji without registering a site emoji" do
      expect { upload }.not_to change(CustomEmoji, :count)
      expect(response.status).to eq(201)
      expect(response.parsed_body).to include("name" => "leseeule")
      expect(Emoji.exists?("leseeule")).to be(false)
    end

    it "keeps member and child moderation rights separate from management" do
      specialists.add(member)
      sign_in(member)
      upload
      expect(response.status).to eq(403)
      upload("/zlb-community/c/#{child.id}/emojis")
      expect(response.status).to eq(404)
    end

    it "rejects a stale upload after moderation has been withdrawn" do
      members.add(manager)
      mods.remove(manager)
      upload
      expect(response.status).to eq(403)
    end

    it "protects standard names, local duplicates and the shortcode format" do
      upload
      expect(response.status).to eq(201)
      SiteSetting.emoji_deny_list = "forbidden"
      ["leseeule", "books", "forbidden", "bad:name", "a" * 33, ["name"]].each do |name|
        upload(name:)
        expect(response.status).to eq(400)
      end
      get "#{path}.json"
      expect(response.parsed_body.fetch("emojis").pluck("name")).to eq(["leseeule"])
    end

    it "rejects invalid data, oversized files and oversized pixel dimensions" do
      large = Vips::Image.black(129, 10).pngsave_buffer
      [
        "invalid!",
        Base64.strict_encode64("<svg/>"),
        "A" * 100_004,
        Base64.strict_encode64(large),
      ].each do |image|
        upload(image:)
        expect(response.status).to eq(400)
      end
      get "#{path}.json"
      expect(response.parsed_body.fetch("emojis")).to be_empty
    end

    it "enforces the limit per community" do
      sign_in(admin)
      stub_const(ZlbCommunity::CommunityEmoji, :LIMIT, 1) do
        upload
        expect(response.status).to eq(201)
        upload(name: "zweites")
        expect(response.status).to eq(400)
        upload(other_path)
        expect(response.status).to eq(201)
      end
    end
  end

  describe "#index" do
    it "returns only names and ids for the requested community" do
      upload
      emoji = response.parsed_body
      sign_in(admin)
      upload(other_path, name: "andere_eule")
      other_members.add(member)
      sign_in(member)
      get "#{path}.json"
      expect(response.headers["Cache-Control"]).to include("no-store")
      expect(response.parsed_body.fetch("emojis")).to eq([emoji])
      expect(emoji.keys).to contain_exactly("id", "name")
    end

    it "rejects outsiders and disabled emojis" do
      sign_in(outsider)
      get "#{path}.json"
      expect(response.status).to eq(403)
      sign_in(manager)
      SiteSetting.enable_emoji = false
      get "#{path}.json"
      expect(response.status).to eq(404)
      upload
      expect(response.status).to eq(404)
    end
  end

  describe "#show" do
    it "requires a community role even for readers who can see the category" do
      upload
      image_path = "#{path}/#{response.parsed_body.fetch("id")}.png"
      specialists.add(outsider)
      sign_in(outsider)
      expect(outsider.guardian.can_see_category?(root)).to be(true)
      get image_path
      expect(response.status).to be_in([403, 404])
      sign_out
      get image_path
      expect(response.status).to be_in([403, 404])
    end

    it "checks access on direct image reads, including after leaving" do
      upload
      image_path = "#{path}/#{response.parsed_body.fetch("id")}.png"
      sign_in(member)
      get image_path
      expect(response.media_type).to eq("image/png")
      expect(response.headers["Cache-Control"]).to include("no-store")
      expect(Vips::Image.pngload_buffer(response.body).has_alpha?).to be(true)
      members.remove(member)
      get image_path
      expect(response.status).to be_in([403, 404])
      expect(response.media_type).not_to eq("image/png")
    end
  end

  describe "#destroy" do
    it "scopes image access and deletion to the root even for someone managing both communities" do
      upload
      id = response.parsed_body.fetch("id")
      sign_in(member)
      delete "#{path}/#{id}.json"
      expect(response.status).to eq(403)
      sign_in(admin)
      get "#{other_path}/#{id}.png"
      expect(response.status).to eq(404)
      delete "#{other_path}/#{id}.json"
      expect(response.status).to eq(404)
      sign_in(manager)
      delete "#{path}/#{id}.json"
      expect(response.status).to eq(204)
      get "#{path}/#{id}.png"
      expect(response.status).to eq(404)
    end

    it "does not transfer a retired community's collection to a new community" do
      upload
      expect(response.status).to eq(201)
      root.category_community_group.destroy!
      link_community(root, members, mods.id => :full, specialists.id => :full)
      get "#{path}.json"
      expect(response.parsed_body.fetch("emojis")).to be_empty
    end
  end
end
