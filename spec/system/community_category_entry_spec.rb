# frozen_string_literal: true

RSpec.describe "Community category entry" do
  fab!(:admin)
  fab!(:group)
  fab!(:category, :category_with_definition)
  fab!(:child) { Fabricate(:category, parent_category: category) }
  fab!(:ordinary, :category)
  let(:dashboard) { "/zlb-community/c/#{category.id}/dashboard" }

  before do
    enable_current_plugin
    SiteSetting.navigation_menu = "sidebar"
    category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = group.id
    category.save_custom_fields
    ZlbCommunity::CategoryCommunityGroup.create!(category:, group:)
  end

  it "opens the dashboard from the category list and keeps the community's forum accessible" do
    SiteSetting.desktop_category_page_style = "categories_boxes"
    sign_in(admin)
    visit "/categories"
    find(".category-boxes .parent-box-link[href='#{category.url}']", match: :first).click
    expect(page).to have_current_path(dashboard)
    find(".qa-dashboard-forum .w-community-card__link").click
    expect(page).to have_css(".w-community-category-header")
    expect(page).to have_current_path(category.url)
  end

  it "opens the matching dashboard from a topic list badge" do
    Fabricate(:post, topic: Fabricate(:topic, category:))
    sign_in(admin)
    visit "/latest"
    find(".topic-list .badge-category__wrapper[href='#{category.url}']", match: :first).click
    expect(page).to have_current_path(dashboard)
  end

  it "only sends community roots to their dashboard from the standard sidebar" do
    [category, child, ordinary].each do |target|
      admin.sidebar_section_links.create!(linkable: target)
    end
    sign_in(admin)
    visit "/latest"
    find(".sidebar-section-link-wrapper a[href='#{ordinary.url}']").click
    expect(page).to have_current_path(ordinary.url)
    find(".sidebar-section-link-wrapper a[href='#{child.url}']").click
    expect(page).to have_current_path(child.url)
    visit "/latest"
    find(".sidebar-section-link-wrapper a[href='#{category.url}']").click
    expect(page).to have_current_path(dashboard)
    page.go_back
    expect(page).to have_current_path("/latest")
    visit category.url
    expect(page).to have_css(".w-community-category-header")
    expect(page).to have_current_path(category.url)
  end

  it "keeps the public category accessible to non-members without dashboard permission" do
    SiteSetting.desktop_category_page_style = "categories_only"
    sign_in(Fabricate(:user))
    visit "/categories"
    find(".category-list a[href='#{category.url}']", match: :first).click
    expect(page).to have_current_path(category.url)
  end
end
