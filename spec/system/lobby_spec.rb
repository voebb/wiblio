# frozen_string_literal: true

RSpec.describe "Community Lobby" do
  fab!(:group) { Fabricate(:group, name: "drums-lover-group", full_name: nil) }
  fab!(:user)
  fab!(:category)
  fab!(:chat_channel) { Fabricate(:chat_channel, chatable: category) }
  fab!(:post_1) { Fabricate(:post, topic: Fabricate(:topic, category: category)) }
  fab!(:event) { Fabricate(:event, post: post_1, chat_channel_id: chat_channel.id) }

  let(:lobby) { PageObjects::Pages::ZlbCommunityLobby.new }

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.chat_allowed_groups = Group::AUTO_GROUPS[:everyone].to_s
    ZlbCommunity::CategoryCommunityGroup.create!(category: category, group: group)
    Fabricate(:event_date, event: event, starts_at: 30.minutes.from_now, ends_at: 2.hours.from_now)
    group.add(user)
    sign_in(user)
  end

  it "shows the join overlay for a user who has not joined the channel yet" do
    lobby.visit(category.id, event.id)

    expect(page).to have_css("h1", text: "LOBBY")
    expect(page).to have_css("h2", text: "DRUMS-LOVER-GROUP")

    expect(lobby).to have_join_overlay
    expect(lobby).to have_no_chat_composer
    expect(lobby).to have_leave_button
    expect(lobby).to have_participant_badge
  end

  context "when the users is already a channel member" do
    before do
      Chat::UserChatChannelMembership.create!(
        user: user,
        chat_channel: chat_channel,
        following: true,
      )
    end

    it "renders the lobby chat without a join overlay" do
      lobby.visit(category.id, event.id)

      expect(page).to have_css("h1", text: "LOBBY")
      expect(page).to have_css("h2", text: "DRUMS-LOVER-GROUP")

      expect(lobby).to have_no_join_overlay
      expect(lobby).to have_chat_composer
      expect(lobby).to have_leave_button
      expect(lobby).to have_participant_badge
    end
  end
end
