# frozen_string_literal: true

RSpec.describe "Community Welcome Page" do
  fab!(:group) { Fabricate(:group, name: "drums-lover-group", full_name: nil) }
  fab!(:category) do
    Fabricate(:category, custom_fields: { ZlbCommunity::COMMUNITY_GROUP_ID => group.id })
  end
  fab!(:user)
  fab!(:inviter, :admin)

  before do
    SiteSetting.zlb_community_enabled = true
    ZlbCommunity::CategoryCommunityGroup.create!(category:, group:)
    group.add_owner(inviter)
    group.add(user)
  end

  it "shows welcome messages and a link to the community dashboard" do
    sign_in(user)
    visit "/zlb-community/c/#{category.id}/welcome"
    expect(page).to have_css("h1", text: "YOU ARE IN!")
    expect(page).to have_css(".qa-header-subtitle", text: "YOUR COMMUNITY: DRUMS-LOVER-GROUP")
    expect(page).to have_content("We sent you an email to verify your email address")
    expect(page).to have_link("Go to Community", href: "/zlb-community/c/#{category.id}/dashboard")
    expect(page).to have_no_css(".qa-welcome-events")
  end

  it "skips the message about email confirmation if the users's email is confirmed" do
    user.activate
    sign_in(user)
    visit "/zlb-community/c/#{category.id}/welcome"
    expect(page).to have_css("h1", text: "YOU ARE IN!")
    expect(page).to have_css(".qa-header-subtitle", text: "YOUR COMMUNITY: DRUMS-LOVER-GROUP")
    expect(page).to have_no_content("We sent you an email to verify your email address")
    expect(page).to have_link("Go to Community", href: "/zlb-community/c/#{category.id}/dashboard")
    expect(page).to have_no_css(".qa-welcome-events")
  end

  context "when the group has a full name" do
    fab!(:group) { Fabricate(:group, name: "something_else", full_name: "Drum Lovers Group") }

    it "uses the full name as community name" do
      sign_in(user)
      visit "/zlb-community/c/#{category.id}/welcome"
      expect(page).to have_css(".qa-header-subtitle", text: "YOUR COMMUNITY: DRUM LOVERS GROUP")
    end
  end

  context "when there is an upcoming event with a chat channel" do
    let(:lobby) { PageObjects::Pages::ZlbCommunityLobby.new }
    let(:chat_channel) { Fabricate(:chat_channel, chatable: category) }
    let(:topic_category) { category }
    let(:topic) { Fabricate(:topic, category: topic_category) }
    let(:post) { Fabricate(:post, topic:) }
    let(:event) { Fabricate(:event, post:, chat_channel_id: chat_channel.id) }

    before do
      SiteSetting.chat_allowed_groups = Group::AUTO_GROUPS[:everyone].to_s
      Fabricate(:event_date, event:, starts_at: 30.minutes.from_now, ends_at: 2.hours.from_now)

      sign_in(user)
    end

    it "shows a link to the event lobby chat" do
      visit "/zlb-community/c/#{category.id}/welcome"
      expect(page).to have_css("h1", text: "YOU ARE IN!")
      expect(page).to have_link(
        "Go to Community",
        href: "/zlb-community/c/#{category.id}/dashboard",
      )
      expect(page).to have_css(".qa-welcome-events")
      within(".qa-welcome-events") do
        expect(page).to have_link(
          "Go to Lobby",
          href: "/zlb-community/c/#{category.id}/event/#{event.id}/lobby",
        )
      end
    end

    context "when topic is in a subcategory of the community category" do
      let(:topic_category) { Fabricate(:category, parent_category: category) }

      it "uses the community category id in the lobby link" do
        visit "/zlb-community/c/#{category.id}/welcome"

        within(".qa-welcome-events") do
          expect(page).to have_link(
            "Go to Lobby",
            href: "/zlb-community/c/#{category.id}/event/#{event.id}/lobby",
          )
        end
      end
    end

    it "closes the chat drawer when navigating to the lobby" do
      SiteSetting.chat_enabled = true
      chat_page = PageObjects::Pages::Chat.new

      visit "/zlb-community/c/#{category.id}/welcome"
      chat_page.prefers_drawer
      chat_page.open_from_header
      expect(page).to have_css("body.chat-drawer-active")

      find(".qa-go-to-lobby").click
      expect(lobby).to have_join_overlay

      expect(page).to have_no_css("body.chat-drawer-active")
    end

    it "allows to join the lobby chat and move on to the event topic" do
      visit "/zlb-community/c/#{category.id}/welcome"
      find(".qa-go-to-lobby").click

      expect(lobby).to have_join_overlay
      expect(lobby).to have_join_title(I18n.t("js.zlb_community.chat.join.title"))

      lobby.enter

      expect(lobby).to have_no_join_overlay
      expect(lobby).to have_chat_composer
      expect(lobby).to have_leave_button

      lobby.click_leave_button

      expect(lobby).to have_leave_modal

      lobby.confirm_leave

      expect(page).to have_css("h1", text: post.topic.title)
      expect(page).to have_current_path("/t/#{post.topic.slug}/#{post.topic.id}")
    end
  end

  context "for a user not in the community group" do
    fab!(:other_user, :user)

    it "shows not found" do
      sign_in(other_user)
      visit "/zlb-community/c/#{category.id}/welcome"
      expect(page).to have_css(".page-not-found, .not-found-container")
    end
  end

  context "for a non-community category" do
    fab!(:other_category, :category)

    it "shows not found" do
      sign_in(user)
      visit "/zlb-community/c/#{other_category.id}/welcome"
      expect(page).to have_css(".page-not-found, .not-found-container")
    end
  end
end
