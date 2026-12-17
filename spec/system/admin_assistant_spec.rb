# frozen_string_literal: true

return unless defined?(DiscourseAi::Agents::AdminAssistant)

require_relative "../support/admin_assistant"

RSpec.describe "Wiblio admin assistant" do
  include_context "with the Wiblio admin assistant"

  let(:drawer) { PageObjects::Pages::ChatDrawer.new }

  before do
    SiteSetting.navigation_menu = "sidebar"
    sign_in(admin)
  end

  it "opens the existing bot chat over the admin dashboard and keeps community creation outside it" do
    channel = Fabricate(:direct_message_channel, users: [admin, bot_user])

    visit "/admin"
    expect(page).to have_no_css(".w-community-create-link")
    find("#d-sidebar .w-admin-assistant .d-icon-far-discobot").click

    expect(drawer).to have_open_channel(channel)
    expect(page).to have_current_path("/admin")
    expect(page.windows.size).to eq(1)
    expect(page).to have_no_css("#reply-control.open")

    visit "/latest"
    expect(page).to have_css(".w-community-create-link")
    expect(page).to have_no_css(".w-admin-assistant")
  end

  it "closes the narrow navigation so the new direct chat can receive input" do
    page.current_window.resize_to(390, 844)
    visit "/admin"
    find(".header-sidebar-toggle button, .hamburger-dropdown button", match: :first).click
    find(".w-admin-assistant").click

    expect(page).to have_no_css(".hamburger-panel")
    input = find(".chat-drawer.is-expanded .chat-composer textarea")
    input.click
    expect(input).to match_css(":focus")
    expect(page).to have_current_path("/admin")
    channel = Chat::Channel.find(find(".chat-drawer .chat-channel")["data-id"])
    expect(channel.allowed_user_ids).to contain_exactly(admin.id, bot_user.id)
  end
end
