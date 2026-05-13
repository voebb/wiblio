# frozen_string_literal: true

RSpec.describe "Chat Links" do
  fab!(:group)
  fab!(:user)
  fab!(:category)
  let(:community) { ZlbCommunity::CategoryCommunityGroup.create!(category: category, group: group) }

  before do
    enable_current_plugin
    SiteSetting.chat_enabled = true
    SiteSetting.chat_allowed_groups = Group::AUTO_GROUPS[:everyone].to_s
    SiteSetting.chat_separate_sidebar_mode = "always"

    community
    group.add(user)
    sign_in(user)

    page.execute_script(
      "window.localStorage.setItem('discourse_chat_preferred_mode', '\"FULL_PAGE_CHAT\"');",
    )
  end

  # Regression tests for https://zlb.openproject.eu/wp/454
  it "redirects to community dashboard, when opening chat after visiting root page" do
    visit "/"
    # redirects to dashboard
    expect(page).to have_current_path("/zlb-community/c/#{category.id}/dashboard")
    find("li.chat-header-icon").click
    expect(page).to have_current_path("/chat/browse/open")
    find("#d-sidebar button.sidebar__panel-switch-button", text: "Forum").click
    expect(page).to have_current_path("/zlb-community/c/#{category.id}/dashboard")
  end

  context "when on mobile screen", mobile: true do
    it "redirects to community dashboard, when opening chat after visiting root page" do
      visit "/"
      # redirects to dashboard
      expect(page).to have_current_path("/zlb-community/c/#{category.id}/dashboard")
      find("li.chat-header-icon").click
      expect(page).to have_current_path("/chat/channels")
      click_link "Forum"
      expect(page).to have_current_path("/zlb-community/c/#{category.id}/dashboard")
    end
  end
end
