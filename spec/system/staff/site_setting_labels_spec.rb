# frozen_string_literal: true

RSpec.describe "Wiblio plugin settings" do
  fab!(:admin)
  let(:settings) { PageObjects::Pages::AdminSiteSettings.new }

  %i[de en].each do |locale|
    it "shows all five labels and help texts in #{locale}" do
      enable_current_plugin
      SiteSetting.default_locale = locale.to_s
      admin.update!(locale: locale.to_s)
      sign_in(admin)
      visit "/admin/plugins"
      find("[data-plugin-name='wiblio'] .admin-plugins-list__name").click
      click_link(I18n.t("admin_js.admin.plugins.change_settings_short", locale:))

      expect(page).to have_text(I18n.t("zlb_community.plugin_description", locale:))
      labels = I18n.t("zlb_community.setting_labels", locale:)
      labels.each do |key, label|
        row = settings.find_setting(key.to_s)
        expect(row).to have_css(".setting-label h3", text: label)
        expect(row).to have_text(I18n.t("site_settings.#{key}", locale:))
      end

      fill_in "setting-filter", with: labels.fetch(:zlb_community_nav_category)
      expect(page).to have_css(".row.setting", count: 1)
      expect(settings.find_setting("zlb_community_nav_category")).to be_visible
    end
  end
end
