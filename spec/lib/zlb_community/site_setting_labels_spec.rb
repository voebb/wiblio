# frozen_string_literal: true

RSpec.describe "Wiblio settings in the admin interface" do
  def settings_for(locale, search: false)
    I18n.with_locale(locale) do
      SiteSetting.all_settings(filter_plugin: "wiblio", basic_attributes: search).index_by do |row|
        row[:setting]
      end
    end
  end

  it "localizes labels and descriptions without changing the saved setting keys" do
    enable_current_plugin
    category = Fabricate(:category)
    SiteSetting.zlb_community_nav_category = category.id

    %i[de en].each do |locale|
      rows = settings_for(locale)
      expect(rows.keys).to contain_exactly(
        :zlb_community_enabled,
        :zlb_community_nav_category,
        :zlb_community_creation_allowed_groups,
        :wiblio_admin_assistant_enabled,
        :wiblio_hide_about_page,
      )
      rows.each_value do |row|
        expect(row[:humanized_name]).to include("Wiblio")
        expect(row[:description]).to be_present
        expect(row[:keywords]).to include(row[:humanized_name])
      end
      expect(rows[:zlb_community_nav_category][:value].to_s).to eq(category.id.to_s)
      expect(settings_for(locale, search: true).transform_values { |row| row[:humanized_name] }).to eq(
        rows.transform_values { |row| row[:humanized_name] },
      )
    end
  end

  it "shows the localized activation switch even when disabled and after a locale switch" do
    SiteSetting.zlb_community_enabled = false
    %i[de en de].each do |locale|
      label = locale == :de ? "Wiblio aktivieren" : "Enable Wiblio"
      expect(settings_for(locale)[:zlb_community_enabled][:humanized_name]).to eq(label)
    end
    expect(SiteSetting.humanized_names(:title)).to eq(SiteSetting.humanized_name(:title))
  end
end
