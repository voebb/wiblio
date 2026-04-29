# frozen_string_literal: true

RSpec.describe "Community Dashboard" do
  fab!(:group) { Fabricate(:group, name: "drums-lover-group", full_name: nil) }
  fab!(:user)
  fab!(:category, :category_with_definition)
  let(:community) { ZlbCommunity::CategoryCommunityGroup.create!(category: category, group: group) }

  def expect_sidebar_restricted
    expect(page).to have_css("[data-section-name='community-nav']")
    expect(page).to have_css("[data-section-name='general-nav']")
    %w[community categories].each do |item|
      expect(page).not_to have_css("[data-section-name='#{item}']")
    end
  end

  def expect_sidebar_not_restricted
    expect(page).not_to have_css("[data-section-name='general-nav']")
    %w[community categories].each do |item|
      expect(page).to have_css("[data-section-name='#{item}']")
    end
  end

  shared_examples "redirects to community dashboard" do
    it "renders the dashboard on root" do
      visit "/"
      expect(page).to have_css("h1", text: "drums-lover-group")
      expect(page).to have_current_path("/zlb-community/c/#{category.id}/dashboard")

      expect_sidebar_restricted
    end

    it "links to the dashboard from logo" do
      visit "/zlb-community/c/#{category.id}/dashboard"

      expect(page).to have_css(
        ".home-logo-wrapper-outlet a[href='/zlb-community/c/#{category.id}/dashboard'] #site-logo",
      )
    end
  end

  shared_examples "renders the community dashboard" do
    it "renders the dashboard" do
      SiteSetting.zlb_community_platform_news_url = "/platform"
      SiteSetting.zlb_community_support_url = "/support"
      SiteSetting.zlb_community_feedback_url = "/feedback"

      visit "/zlb-community/c/#{category.id}/dashboard"
      expect(page).to have_css("h1", text: "drums-lover-group")

      expect(page).to have_css(".qa-dashboard-pinned-topic")
      expect(page).to have_css(".qa-dashboard-pinned-topic .topic-list-item", count: 1)
      expect(page).to have_css(".qa-dashboard-pinned-topic .main-link", text: category.topic.title)
      expect(page).to have_css(
        ".qa-dashboard-pinned-topic .posters [data-user-card='#{category.topic.user.username}']",
      )
      expect(page).not_to have_css(".qa-dashboard-pinned-topic .category")

      expect_sidebar_restricted
      within("[data-section-name='general-nav']") do |general_nav|
        expect(general_nav).to have_link("Platform News", href: "/platform")
        expect(general_nav).to have_link("Support", href: "/support")
        expect(general_nav).to have_link("Feedback", href: "/feedback")
      end
    end

    it "skips rendering general nav links if they are not configured" do
      SiteSetting.zlb_community_platform_news_url = "/platform"

      visit "/zlb-community/c/#{category.id}/dashboard"
      within("[data-section-name='general-nav']") do |general_nav|
        expect(general_nav).to have_link("Platform News", href: "/platform")
        expect(general_nav).not_to have_link("Support")
        expect(general_nav).not_to have_link("Feedback")
      end
    end

    context "when the group has a full name" do
      fab!(:group) { Fabricate(:group, name: "something_else", full_name: "Drum Lovers Group") }

      it "uses the full name as community name" do
        visit "/zlb-community/c/#{category.id}/dashboard"
        expect(page).to have_css("h1", text: "Drum Lovers Group")

        expect_sidebar_restricted
      end
    end
  end

  shared_examples "does not redirect to the community dashboard" do
    it "does not redirect to the community dashboard on root" do
      visit "/"

      expect(page).to have_css(".discourse-root")
      expect(page).not_to have_current_path("/zlb-community/c/#{category.id}/dashboard")
    end

    it "links to discourse root from logo" do
      visit "/"

      expect(page).to have_css(".home-logo-wrapper-outlet a[href='/'] #site-logo")
    end
  end

  shared_examples "does not render the community dashboard" do
    it "shows not found instead of the dashboard" do
      visit "/zlb-community/c/#{category.id}/dashboard"
      expect(page).to have_css(".page-not-found, .not-found-container")
    end

    include_examples "does not redirect to the community dashboard"
  end

  shared_examples "sets the dashboard category as the search context" do
    let(:search_page) { PageObjects::Pages::Search.new }

    it "sets the search context" do
      visit "/zlb-community/c/#{category.id}/dashboard"

      search_page.click_search_icon

      first_option = all(".search-menu .results .search-menu-assistant-item")[0]

      expect(first_option).to have_css(".badge-category__name", text: category.name)
    end
  end

  before { community }

  context "with zlb_community plugin enabled" do
    before { enable_current_plugin }

    context "for a community member" do
      before do
        group.add(user)
        sign_in(user)
      end

      include_examples "renders the community dashboard"
      include_examples "redirects to community dashboard"
      include_examples "sets the dashboard category as the search context"

      context "for a non community category" do
        let(:community) { nil }

        include_examples "does not render the community dashboard"
      end

      context "for an admin" do
        fab!(:user) { Fabricate(:user, admin: true) }

        include_examples "renders the community dashboard"
        include_examples "does not redirect to the community dashboard"
      end

      context "for a moderator" do
        fab!(:user) { Fabricate(:user, moderator: true) }

        include_examples "renders the community dashboard"
        include_examples "does not redirect to the community dashboard"
      end
    end

    context "for a non community user" do
      before { sign_in(user) }

      include_examples "does not render the community dashboard"
    end
  end

  context "with zlb_community plugin disabled" do
    context "for a community member" do
      before do
        group.add(user)
        sign_in(user)
      end

      include_examples "does not render the community dashboard"
    end
  end
end
