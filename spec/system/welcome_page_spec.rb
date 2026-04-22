# frozen_string_literal: true

RSpec.describe "Community Welcome Page" do
  fab!(:group)
  fab!(:category)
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
    expect(page).to have_css("h1", text: I18n.t("js.zlb_community.welcome.title"))
    expect(page).to have_content("We sent you an email to verify your email address")
    expect(page).to have_link("Go to Community", href: "/zlb-community/c/#{category.id}/dashboard")
    expect(page).to have_no_css(".qa-welcome-events")
  end

  it "skips the message about email confirmation if the users's email is confirmed" do
    user.activate
    sign_in(user)
    visit "/zlb-community/c/#{category.id}/welcome"
    expect(page).to have_css("h1", text: I18n.t("js.zlb_community.welcome.title"))
    expect(page).to have_no_content("We sent you an email to verify your email address")
    expect(page).to have_link("Go to Community", href: "/zlb-community/c/#{category.id}/dashboard")
    expect(page).to have_no_css(".qa-welcome-events")
  end

  context "when there is an upcoming event with a chat channel" do
    fab!(:chat_channel)

    before do
      post = Fabricate(:post, topic: Fabricate(:topic, category:))
      event = Fabricate(:event, post:, chat_channel:)
      Fabricate(:event_date, event:, starts_at: 30.minutes.from_now, ends_at: 2.hours.from_now)

      sign_in(user)
    end

    it "shows a link to the event chat channel" do
      visit "/zlb-community/c/#{category.id}/welcome"
      expect(page).to have_css("h1", text: I18n.t("js.zlb_community.welcome.title"))
      expect(page).to have_link(
        "Go to Community",
        href: "/zlb-community/c/#{category.id}/dashboard",
      )
      expect(page).to have_css(".qa-welcome-events")
      within(".qa-welcome-events") do
        expect(page).to have_link(
          "Go to Lobby",
          href: "/chat/c/#{chat_channel.slug}/#{chat_channel.id}",
        )
      end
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
