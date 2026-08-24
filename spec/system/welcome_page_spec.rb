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

  context "when there is an upcoming event without chat" do
    let(:topic_category) { category }
    let(:topic) { Fabricate(:topic, category: topic_category, title: "Our 16th birthday bash") }
    let(:post) { Fabricate(:post, topic:) }
    let(:event) { Fabricate(:event, post:, chat_enabled: false) }

    before do
      Fabricate(:event_date, event:, starts_at: 30.minutes.from_now, ends_at: 2.hours.from_now)

      sign_in(user)
    end

    it "shows the event without a link to the lobby" do
      visit "/zlb-community/c/#{category.id}/welcome"
      expect(page).to have_css("h1", text: "YOU ARE IN!")
      expect(page).to have_link(
        "Go to Community",
        href: "/zlb-community/c/#{category.id}/dashboard",
      )
      expect(page).to have_css(".qa-welcome-events")
      within(".qa-welcome-events") do
        expect(page).to have_content("Our 16th birthday bash")
        expect(page).to have_no_link("Go to Lobby")
      end
    end
  end

  context "when there is an upcoming event with a chat channel" do
    let(:lobby) { PageObjects::Pages::ZlbCommunityLobby.new }
    let(:chat_channel) { Fabricate(:chat_channel, chatable: category) }
    let(:topic_category) { category }
    let(:topic) { Fabricate(:topic, category: topic_category, title: "Celebrating autumn again") }
    let(:post) { Fabricate(:post, topic:) }
    let(:event) { Fabricate(:event, post:, chat_channel_id: chat_channel.id, chat_enabled: true) }

    before do
      SiteSetting.chat_allowed_groups = Group::AUTO_GROUPS[:everyone].to_s
      Fabricate(:event_date, event:, starts_at: 30.minutes.from_now, ends_at: 2.hours.from_now)

      sign_in(user)
    end

    it "shows the event with a link to the lobby chat" do
      visit "/zlb-community/c/#{category.id}/welcome"
      expect(page).to have_css("h1", text: "YOU ARE IN!")
      expect(page).to have_link(
        "Go to Community",
        href: "/zlb-community/c/#{category.id}/dashboard",
      )
      expect(page).to have_css(".qa-welcome-events")
      within(".qa-welcome-events") do
        expect(page).to have_content("Celebrating autumn again")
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

    it "has no chat and user menu icons in header" do
      SiteSetting.chat_enabled = true

      visit "/zlb-community/c/#{category.id}/welcome"
      expect(page).to have_css("h1", text: "YOU ARE IN!")

      expect(page).to have_no_css(".chat-header-icon")
      expect(page).to have_no_css(".user-menu")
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
