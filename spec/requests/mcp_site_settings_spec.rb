# frozen_string_literal: true

require_relative "../support/mcp_request_helpers"

RSpec.describe "Wiblio site settings over MCP" do
  include_context "with a Wiblio MCP client"

  fab!(:admin)
  let(:read_scope) { "mcp:site-settings:read" }
  let(:write_scope) { "mcp:site-settings:write" }
  let(:search) { "wiblio_find_site_settings" }
  let(:list) { "discourse_list_site_settings" }
  let(:update) { "discourse_update_site_setting" }

  before do
    [search, list, update].each do |identifier|
      McpPrimitive.find_or_initialize_by(kind: "tool", identifier: identifier).update!(
        enabled: true,
      )
    end
  end

  it "finds a technical name from separated words and offers native setting metadata" do
    token = token_for(admin, read_scope)
    call_tool(token, search, query: "site description", limit: 1)
    first = result.fetch("site_settings").sole
    expect(first).to include(
      "setting" => "site_description",
      "value" => SiteSetting.site_description,
      "editable_by_this_tool" => true,
    )
    expect(first.fetch("description")).to be_present
    expect(result.dig("meta", "next_offset")).to eq(1)
    call_tool(token, search, query: "site description", limit: 1, offset: 1)
    expect(result.fetch("site_settings").sole.fetch("setting")).not_to eq("site_description")
  end

  it "searches the localized description without searching or returning credential values" do
    SiteSetting.google_oauth2_client_secret = "wiblio-search-sensitive-example"

    token = token_for(admin, read_scope)
    call_tool(token, search, query: "reserviert werden", locale: "de")
    expect(result.fetch("site_settings").pluck("setting")).to include("reviewable_claiming")

    call_tool(token, search, query: "google_oauth2_client_secret")
    expect(result.fetch("site_settings").first).to include(
      "setting" => "google_oauth2_client_secret",
      "secret" => true,
      "value" => nil,
      "default" => nil,
      "editable_by_this_tool" => false,
    )
    expect(response.body).not_to include("wiblio-search-sensitive-example")
    call_tool(token, search, query: "wiblio-search-sensitive-example")
    expect(result.fetch("site_settings")).to be_empty
  end

  it "requires a website administrator even when a non-admin has both scopes" do
    token = token_for(manager, read_scope, write_scope)
    call_tool(token, search, query: "reviewable claiming")
    expect(response.status).to eq(403)
    call_tool(token, list, names: ["reviewable_claiming"])
    expect(response.status).to eq(403)
    call_tool(
      token,
      update,
      setting: "reviewable_claiming",
      operation: "set",
      expected_current_value: SiteSetting.reviewable_claiming,
      value: "optional",
      confirm_change: true,
    )
    expect(response.status).to eq(403)
    expect(SiteSetting.reviewable_claiming).to eq("disabled")
  end

  it "uses native confirmation, current-value checks, audit and reset in the settings flow" do
    desired = {
      setting: "reviewable_claiming",
      operation: "set",
      expected_current_value: "disabled",
      value: "optional",
      confirm_change: true,
    }
    call_tool(token_for(admin, read_scope), update, desired)
    expect(response.status).to eq(403)
    expect(SiteSetting.reviewable_claiming).to eq("disabled")

    token = token_for(admin, read_scope, write_scope)
    call_tool(token, list, names: ["reviewable_claiming"])
    expect(result.fetch("site_settings").sole).to include("value" => "disabled")

    call_tool(token, update, desired.except(:confirm_change))
    expect(response.parsed_body.dig("error", "code")).to eq(-32_602)
    expect(SiteSetting.reviewable_claiming).to eq("disabled")

    call_tool(token, update, desired.merge(expected_current_value: "required"))
    expect(response.parsed_body.dig("result", "isError")).to eq(true)
    expect(SiteSetting.reviewable_claiming).to eq("disabled")

    call_tool(token, update, desired)
    expect(result).to include("verified" => true, "updated" => true)
    expect(SiteSetting.reviewable_claiming).to eq("optional")

    call_tool(
      token,
      update,
      setting: "reviewable_claiming",
      operation: "reset_to_default",
      expected_current_value: "optional",
      confirm_change: true,
    )
    expect(result.dig("after", "value")).to eq("disabled")
    expect(SiteSetting.reviewable_claiming).to eq("disabled")
    expect(
      UserHistory.where(
        action: UserHistory.actions[:change_site_setting],
        subject: "reviewable_claiming",
        acting_user: admin,
      ).count,
    ).to eq(2)
  end
end
