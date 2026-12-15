# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe "Community permission inspector" do
  include_context "with separately moderated communities"

  it "opens from Wiblio settings and only shows the result for the selected account" do
    root.update!(name: "Atelier")
    other.update!(name: "Zukunft")
    sign_in(admin)
    visit "/admin/plugins/wiblio/permissions"
    expect(page).to have_css('a[href="/admin/plugins/wiblio/permissions"]')
    within(".w-permissions") do
      expect(page).to have_css("button.btn-primary:disabled")
      find(".user-chooser summary").click
      find(".user-chooser input").fill_in(with: member.username)
      find(".select-kit-row", text: member.username).click
      find("button.btn-primary").click
      expect(page).to have_css(".w-permissions__decision", text: "Missing responsibility")
      expect(page).to have_css(".w-permissions__result", text: "main category")
      find(".w-permissions__result a").click
    end
    expect(page).to have_current_path(%r{#{Regexp.escape(root.slug_url_without_id)}/edit})
    expect(page).to have_no_css(".w-permissions")
  end
end
