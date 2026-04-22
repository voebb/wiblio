# frozen_string_literal: true

RSpec.describe "User preferences interface" do
  fab!(:user)

  before { sign_in(user) }

  context "when the plugin is not enabled" do
    it "has the user home setting" do
      visit "/u/#{user.username}/preferences/interface"

      expect(page).to have_css('.user-preferences [data-setting-name="user-home"]')
    end
  end

  context "when the plugin is enabled" do
    before { enable_current_plugin }

    it "hides the user-home setting" do
      visit "/u/#{user.username}/preferences/interface"

      expect(page).to have_no_css(
        '.user-preferences [data-setting-name="user-home"]',
        visible: true,
      )
    end
  end
end
