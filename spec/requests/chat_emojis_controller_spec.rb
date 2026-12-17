# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe ZlbCommunity::ChatEmojisController do
  include_context "with separately moderated communities"

  before do
    skip unless defined?(::Chat::MessageReactor)
    require "vips"
    SiteSetting.enable_emoji = true
    SiteSetting.chat_enabled = true
    SiteSetting.chat_allowed_groups = Group::AUTO_GROUPS[:everyone].to_s
    members.add(moderator)
    other_members.add(member)
    sign_in(member)
  end

  let(:image) { Base64.strict_encode64(Vips::Image.black(8, 8, bands: 4).pngsave_buffer) }
  let!(:owl) { ZlbCommunity::CommunityEmoji.new(root.id).add!(admin, "owl_local", image) }
  let!(:second_owl) { ZlbCommunity::CommunityEmoji.new(other.id).add!(admin, "owl_local", image) }

  def catalog(channel)
    get "/zlb-community/chat/#{channel.id}/emojis.json"
    expect(response.status).to eq(200)
    expect(response.headers["Cache-Control"]).to include("no-store")
    response.parsed_body.fetch("emojis").pluck("id")
  end

  describe "#index" do
    it "only lists shared collections, even when the same name exists twice" do
      channel = Fabricate(:direct_message_channel, users: [member, moderator])
      expect(catalog(channel)).to eq([owl[:id]])
      other_members.add(moderator)
      expect(catalog(channel)).to contain_exactly(owl[:id], second_owl[:id])
      members.remove(moderator)
      expect(catalog(channel)).to eq([second_owl[:id]])
      sign_in(outsider)
      get "/zlb-community/chat/#{channel.id}/emojis.json"
      expect(response.status).to be_in([403, 404])
    end

    it "requires all group chat participants to belong to the same community" do
      channel = Fabricate(:direct_message_channel, users: [member, moderator, outsider])
      channel.membership_for(outsider).update!(muted: true)
      expect(catalog(channel)).to be_empty
      members.add(outsider)
      expect(catalog(channel)).to eq([owl[:id]])
      sign_in(admin)
      expect(catalog(channel)).to be_empty
    end
  end

  describe "chat reactions" do
    def react_to(message, id, action = "add")
      put "/chat/#{message.chat_channel_id}/react/#{message.id}.json",
          params: {
            emoji: "wce~#{id}",
            react_action: action,
          }
      response.status
    end

    it "accepts a local reaction and rejects another root in a child channel" do
      channel = Fabricate(:category_channel, chatable: child)
      channel.add(member)
      message = Fabricate(:chat_message, chat_channel: channel)
      expect(react_to(message, second_owl[:id])).to eq(400)
      expect(react_to(message, owl[:id])).to eq(200)
      expect(react_to(message, owl[:id], "remove")).to eq(200)
      expect(message.reactions.reload).to be_empty
    end

    it "checks the current intersection on every direct chat reaction" do
      channel = Fabricate(:direct_message_channel, users: [member, moderator])
      message = Fabricate(:chat_message, user: moderator, chat_channel: channel)
      expect(react_to(message, second_owl[:id])).to eq(400)
      expect(react_to(message, owl[:id])).to eq(200)
      members.remove(moderator)
      expect(react_to(message, owl[:id])).to eq(400)
      expect(react_to(message, owl[:id], "remove")).to eq(200)
    end
  end
end
