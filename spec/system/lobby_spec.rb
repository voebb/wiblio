# frozen_string_literal: true

RSpec.describe "Community Lobby" do
  fab!(:group) { Fabricate(:group, name: "drums-lover-group", full_name: nil) }
  fab!(:user) { Fabricate(:user, username: "jennifer", name: "jen", refresh_auto_groups: true) }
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

  it "allows the user to update name and avatar" do
    lobby.visit(category.id, event.id)
    expect(lobby).to have_current_user_pill_username("jennifer")
    expect(lobby).to have_current_user_pill_name("jen")

    lobby.click_current_user_pill
    expect(lobby).to have_user_profile_modal

    lobby.fill_in_display_name("Jenny from the Block")

    file_path = File.absolute_path(file_from_fixtures("logo.jpg"))
    lobby.upload_avatar(file_path)
    expect(lobby).to have_uploaded_avatar_preview
    lobby.save_profile

    expect(lobby).to have_no_user_profile_modal
    expect(lobby).to have_current_user_pill_username("jennifer")
    expect(lobby).to have_current_user_pill_name("Jenny from the Block")

    expect(user.reload.name).to eq("Jenny from the Block")
    expect(user.reload.uploaded_avatar_id).to be_present
    expect(user.reload.uploaded_avatar.original_filename).to match(/logo.jpg/)
  end

  it "discards profile updates when the the form is not submitted" do
    lobby.visit(category.id, event.id)
    expect(lobby).to have_current_user_pill_username("jennifer")
    expect(lobby).to have_current_user_pill_name("jen")

    lobby.click_current_user_pill
    expect(lobby).to have_user_profile_modal

    lobby.fill_in_display_name("Jenny from the Block")

    file_path = File.absolute_path(file_from_fixtures("logo.jpg"))
    lobby.upload_avatar(file_path)
    expect(lobby).to have_uploaded_avatar_preview
    lobby.cancel_profile

    expect(lobby).to have_no_user_profile_modal
    expect(lobby).to have_current_user_pill_username("jennifer")
    expect(lobby).to have_current_user_pill_name("jen")

    expect(user.reload.name).to eq("jen")
    expect(user.reload.uploaded_avatar_id).to be_blank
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
      label = I18n.t("js.zlb_community.chat.leave.title")
      expect(page).to have_css(".qa-lobby-back-to-event[aria-label='#{label}'] .d-icon-xmark")
      expect(lobby).to have_participant_badge
    end
  end
end
