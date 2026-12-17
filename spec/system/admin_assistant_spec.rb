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
end
