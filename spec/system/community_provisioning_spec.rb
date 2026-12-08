# frozen_string_literal: true

RSpec.describe "Community provisioning" do
  fab!(:managers, :group)
  fab!(:manager, :user)
  fab!(:member, :user)

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.enable_category_group_moderation = true
    SiteSetting.zlb_community_creation_allowed_groups = managers.id.to_s
    managers.add(manager)
  end

  it "opens the finished dashboard for a non-staff manager and hides moderation from members" do
    sign_in(manager)
    visit "/"
    find(".zlb-community-create-link").click

    expect(page).to have_current_path("/zlb-community/new-community")
    find("#zlb-community-name").fill_in(with: "Writers Circle")
    find(".zlb-community-create button[type='submit']").click

    expect(page).to have_css(".zlb-community-grid--dashboard")
    category = Category.find_by!(name: "Writers Circle")
    expect(page).to have_current_path("/zlb-community/c/#{category.id}/dashboard")
    expect(page).to have_css(".qa-dashboard-pinned-topic")
    expect(page).to have_css(".qa-dashboard-forum .zlb-community-category-button", count: 4)

    private_child = category.subcategories.find_by!(name: "Moderation")
    expect(page).to have_link("Moderation", href: private_child.url)

    category.community_group.add(member)
    sign_in(member)
    visit "/zlb-community/c/#{category.id}/dashboard"
    expect(page).to have_css(".qa-dashboard-forum .zlb-community-category-button", count: 3)
    expect(page).to have_no_link("Moderation", href: private_child.url)
    expect(page).to have_no_css(".zlb-community-create-link")
  end
end
