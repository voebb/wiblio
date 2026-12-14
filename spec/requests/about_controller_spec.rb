# frozen_string_literal: true

RSpec.describe AboutController do
  fab!(:user)
  fab!(:admin)

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.wiblio_hide_about_page = true
  end

  it "does not serve the About page to a visitor" do
    get "/about"
    expect(response.status).to eq(404)
  end

  it "withholds member statistics and staff lists from signed-in members" do
    sign_in(user)
    get "/about.json"
    expect(response.status).to eq(404)
    expect(response.parsed_body).not_to have_key("about")
  end

  it "also disables the public page for administrators" do
    sign_in(admin)
    get "/about"
    expect(response.status).to eq(404)
  end

  it "restores the core page when the setting is off" do
    SiteSetting.wiblio_hide_about_page = false
    sign_in(user)
    get "/about.json"
    expect(response.status).to eq(200)
    expect(response.parsed_body.fetch("about")).to include("stats", "admin_ids")
  end

  it "leaves the route alone when Wiblio is disabled" do
    SiteSetting.zlb_community_enabled = false
    sign_in(user)
    get "/about.json"
    expect(response.status).to eq(200)
  end
end
