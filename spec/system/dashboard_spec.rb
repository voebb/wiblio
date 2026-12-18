# frozen_string_literal: true

require_relative "../support/event_helpers"

RSpec.describe "Community Dashboard" do
  include ZlbCommunity::EventHelpers

  fab!(:group) do
    Fabricate(
      :group,
      name: "drums-lover-group",
      full_name: nil,
      bio_raw: "Welcome to the **drum** community :drum:",
    )
  end
  fab!(:user, :active_user)
  fab!(:category) { Fabricate(:category_with_definition, slug: "parent-slug") }
  let(:subcategories) do
    [
      Fabricate(
        :category,
        parent_category: category,
        name: "Snares",
        slug: "snares",
        style_type: "icon",
        icon: "far-circle",
      ),
      Fabricate(
        :category,
        parent_category: category,
        name: "Sticks",
        slug: "sticks",
        style_type: "emoji",
        emoji: "coconut",
      ),
      Fabricate(
        :category,
        parent_category: category,
        name: "Kicks",
        style_type: "square",
        slug: "kicks",
      ),
      Fabricate(:category, parent_category: Fabricate(:category), name: "Flutes"),
    ]
  end
  let(:community) do
    ZlbCommunity::CategoryCommunityGroup.create!(category:, group:)
    category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = group.id
    category.save
  end

  fab!(:topic) do
    Fabricate(:topic, category: category, title: "This topic shows up in the topic list")
  end

  fab!(:nav_category) do
    nav_category = Fabricate(:category, name: "Nav Category")
    Fabricate(:category, name: "Help", parent_category: nav_category, id: 50_089)
    Fabricate(:category, name: "Feedback", parent_category: nav_category, id: 50_090)

    nav_category
  end

  def expect_sidebar_restricted(with_general_nav: false)
    expect(page).to have_css("[data-section-name='community-nav']")
    expect(page).to have_css("[data-section-name='general-nav']") if with_general_nav
    expect(page).to have_css("[data-section-name='forum']")
    %w[community categories].each do |item|
      expect(page).not_to have_css("[data-section-name='#{item}']")
    end
  end

  def expect_sidebar_not_restricted
    expect(page).not_to have_css("[data-section-name='general-nav']")
    expect(page).not_to have_css("[data-section-name='forum']")
    %w[community categories].each do |item|
      expect(page).to have_css("[data-section-name='#{item}']")
    end
  end

  shared_examples "redirects to community dashboard" do
    it "renders the dashboard on root" do
      visit "/"
      expect(page).to have_css("h1", text: "DRUMS-LOVER-GROUP")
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
      SiteSetting.zlb_community_nav_category = nav_category.id

      visit "/zlb-community/c/#{category.id}/dashboard"

      # Header
      expect(page).to have_css(".qa-header-title", text: "DRUMS-LOVER-GROUP")
      expect(page).to have_css(".qa-header-subtitle", text: "WELCOME TO THE DRUM COMMUNITY")

      # Forum
      within(".qa-dashboard-forum") do |forum|
        expect(page).to have_text("Forum")
        expect(page).to have_text(
          "Mutual exchange and support. Here we collect topics that are currently on our minds, as well as requests of all kinds.",
        )
        expect(page).to have_link("Snares", href: "/c/parent-slug/snares/#{subcategories[0].id}")
        expect(page).to have_link("Sticks", href: "/c/parent-slug/sticks/#{subcategories[1].id}")
        expect(page).to have_link("Kicks", href: "/c/parent-slug/kicks/#{subcategories[2].id}")
        expect(page).not_to have_text("Flutes")
      end

      # Pinned topic
      expect(page).to have_css(".qa-dashboard-pinned-topic")
      expect(page).to have_css(".qa-dashboard-pinned-topic .topic-list-item", count: 1)
      expect(page).to have_css(".qa-dashboard-pinned-topic .main-link", text: category.topic.title)
      expect(page).to have_css(
        ".qa-dashboard-pinned-topic .posters [data-user-card='#{category.topic.user.username}']",
      )
      expect(page).not_to have_css(".qa-dashboard-pinned-topic .category")

      # Events
      expect(page).to have_no_css(".w-community-upcoming-events", text: "Events")

      # Topic list
      expect(page).to have_css(".qa-dashboard-topic-list-filter-latest", text: "Latest")
      expect(page).to have_css(".qa-dashboard-topic-list-filter-hot", text: "Hot")
      expect(page).to have_css(".qa-dashboard-topic-list .topic-list-item")
      expect(page).to have_css(
        ".qa-dashboard-topic-list .main-link",
        text: "This topic shows up in the topic list",
      )

      expect(page).to have_link("Forum", href: category.url)
      expect(page).to have_css(".qa-dashboard-topic-list-create-topic", text: "Add a new topic")

      # pinned category topic does not show up in topic list
      expect(page).not_to have_css(
        ".qa-dashboard-topic-list .main-link",
        text: category.topic.title,
      )

      # Nav
      expect(page).not_to have_link("Review")
      expect(page).to have_link("Members", href: "/g/drums-lover-group")

      expect_sidebar_restricted(with_general_nav: true)
      within("[data-section-name='general-nav']") do |general_nav|
        expect(general_nav).to have_link("Help", href: "/c/nav-category/help/50089")
        expect(general_nav).to have_link("Feedback", href: "/c/nav-category/feedback/50090")
      end
    end

    it "skips rendering general nav links if they are not configured" do
      SiteSetting.zlb_community_nav_category = ""

      visit "/zlb-community/c/#{category.id}/dashboard"
      expect(page).not_to have_css("[data-section-name='general-nav']")
    end

    context "when the group has a full name" do
      fab!(:group) { Fabricate(:group, name: "something_else", full_name: "Drum Lovers Group") }

      it "uses the full name as community name" do
        visit "/zlb-community/c/#{category.id}/dashboard"
        expect(page).to have_css("h1", text: "DRUM LOVERS GROUP")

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

  before do
    community
    subcategories
  end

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

      it "hides community management from ordinary members" do
        visit "/zlb-community/c/#{category.id}/dashboard"
        expect(page).to have_css(".qa-header-title")
        expect(page).to have_no_css(".w-manage-community")
      end

      context "when the user is a category moderator" do
        fab!(:moderation_group, :group)
        let(:category_moderation_group) do
          Fabricate(:category_moderation_group, category:, group: moderation_group)
        end

        before { category_moderation_group }

        it "does not show the review nav item" do
          moderation_group.add(user)

          visit "/zlb-community/c/#{category.id}/dashboard"
          expect(page).not_to have_link("Review")
        end

        context "when the site enables category moderation" do
          before { SiteSetting.enable_category_group_moderation = true }

          it "refuses to rename the category from an already open dialog after revocation" do
            moderation_group.add(user)
            visit "/zlb-community/c/#{category.id}/dashboard"
            find(".w-manage-community").click
            fill_in "zlb-category-name", with: "Changed after revocation"
            original = category.name
            moderation_group.remove(user)
            find(".w-manager__fields .btn-primary").click
            expect(page).to have_css(".w-manager .alert-error")
            expect(category.reload.name).to eq(original)
            page.refresh
            expect(page).to have_css(".qa-header-title")
            expect(page).to have_no_css(".w-manage-community")
          end

          it "opens community management from the dashboard header only" do
            moderation_group.add(user)
            visit "/zlb-community/c/#{category.id}/dashboard"
            expect(page).to have_css(".w-manage-community", count: 1)
            find(".w-community-header--dashboard .w-manage-community").click
            expect(page).to have_css(".w-manager #zlb-category-name")
          end

          it "opens moderation before the first case and refreshes into the assigned queue" do
            moderation_group.add(user)
            visit "/zlb-community/c/#{category.id}/dashboard"
            within "[data-section-name='community-nav']" do
              expect(page).to have_no_css(
                "[data-link-name='community-dashboard'] .sidebar-section-link-content-badge",
              )
              within "[data-link-name='group-moderator-review-empty']" do
                expect(page).to have_text("Review")
                expect(page).to have_css(".sidebar-section-link-content-badge", exact_text: "0")
              end
              click_link "Review"
            end
            expect(page).to have_current_path("/zlb-community/c/#{category.id}/moderation")
            expect(page).to have_text("No pending reviews")
            page.refresh
            expect(page).to have_text("No pending reviews")

            Fabricate(:reviewable_flagged_post, category:, topic:)
            click_button "Refresh"
            expect(page).to have_text("Post flagged as")
            expect(page).to have_current_path("/review?category_id=#{category.id}&sort_order=score")
            moderation_group.remove(user)
            visit "/zlb-community/c/#{category.id}/dashboard"
            within "[data-section-name='community-nav']" do
              expect(page).to have_no_css("[data-link-name^='group-moderator-review-']")
            end
          end

          it "switches the queue and the active link between two open categories" do
            child = subcategories.first
            CategoryModerationGroup.create!(group: moderation_group, category: child)
            moderation_group.add(user)
            first = Fabricate(:reviewable_flagged_post, category:, topic:)
            second =
              Fabricate(
                :reviewable_flagged_post,
                category: child,
                topic: Fabricate(:topic, category: child),
              )
            visit "/zlb-community/c/#{category.id}/dashboard"
            nav = "[data-section-name='community-nav']"
            within(nav) { find("a[href='/review?category_id=#{category.id}']").click }
            expect(page).to have_css("[data-reviewable-id='#{first.id}']")
            expect(page).to have_no_css("[data-reviewable-id='#{second.id}']")
            within(nav) { click_on "Review · Snares" }
            expect(page).to have_css("[data-reviewable-id='#{second.id}']")
            expect(page).to have_no_css("[data-reviewable-id='#{first.id}']")
            within(nav) do
              expect(page).to have_css("a.active[href^='/review']", count: 1)
              expect(page).to have_css("a.active[href^='/review?category_id=#{child.id}']")
            end
          end

          it "opens the exact child filter and keeps the community sidebar" do
            child = subcategories.first
            CategoryModerationGroup.create!(group: moderation_group, category: child)
            moderation_group.add(user)
            Fabricate(
              :reviewable_flagged_post,
              category: child,
              topic: Fabricate(:topic, category: child),
            )
            visit "/zlb-community/c/#{category.id}/dashboard"
            within "[data-section-name='community-nav']" do
              expect(page).to have_link("Review · Snares", href: "/review?category_id=#{child.id}")
              expect(page).to have_no_css("a[href='/review?category_id=#{category.id}']")
              click_on "Review · Snares"
            end
            expect(page).to have_text("Post flagged as")
            within "[data-section-name='community-nav']" do
              expect(page).to have_link(
                "Dashboard/Home",
                href: "/zlb-community/c/#{category.id}/dashboard",
              )
              expect(page).to have_link("Review · Snares")
            end
          end

          context "when there is something to review" do
            let(:reviewable_flagged_post) { Fabricate(:reviewable_flagged_post, category:, topic:) }

            before { reviewable_flagged_post }

            it "allows user to navigate to the review" do
              moderation_group.add(user)

              visit "/zlb-community/c/#{category.id}/dashboard"
              within "[data-section-name='community-nav']" do |nav|
                expect(nav).to have_link("Review", href: "/review?category_id=#{category.id}")
                expect(nav).to have_css(
                  'a[href^="/review"] .sidebar-section-link-content-badge',
                  text: "1",
                )
              end

              click_on "Review"
              expect(page).to have_text("Post flagged as")

              # Review nav item is still visible
              within "[data-section-name='community-nav']" do |nav|
                expect(nav).to have_link(
                  "Review",
                  href: "/review?category_id=#{category.id}&sort_order=score",
                )
              end
            end
          end
        end
      end

      context "when the community category has no topics yet" do
        fab!(:category) { Fabricate(:category, name: "Empty Community") }
        let(:composer) { PageObjects::Components::Composer.new }

        it "renders an empty topic list with a button to create a topic" do
          visit "/zlb-community/c/#{category.id}/dashboard"

          expect(page).to have_css(".qa-dashboard-topic-list-filter-latest", text: "Latest")
          expect(page).to have_css(".qa-dashboard-topic-list-filter-hot", text: "Hot")
          expect(page).to have_css(".qa-dashboard-topic-list-empty-heading", text: "No topics yet")
          expect(page).to have_css(
            ".qa-dashboard-topic-list-empty-text",
            text: "No topics have been created in this community yet.",
          )
          expect(page).to have_css(".qa-dashboard-topic-list-create-topic", text: "Add a new topic")

          expect(page).to have_no_css(".qa-dashboard-topic-list-forum-link")
          expect(find(".qa-dashboard-forum")).to have_link("Forum", href: category.url)
        end

        it "opens the topic composer when the create topic button is clicked" do
          if Discourse.plugins_by_name.key?("wiblio-topic-type-selection")
            SiteSetting.wiblio_topic_type_selection_enabled = false
          end

          visit "/zlb-community/c/#{category.id}/dashboard"

          find(".qa-dashboard-topic-list-create-topic").click

          expect(composer).to be_opened
          expect(composer.category_chooser).to have_selected_name(category.name)
        end

        it "opens the topic type selection modal when the create topic button is clicked" do
          unless Discourse.plugins_by_name.key?("wiblio-topic-type-selection")
            skip "Requires wiblio-topic-type-selection"
          end

          SiteSetting.wiblio_topic_type_selection_enabled = true

          visit "/zlb-community/c/#{category.id}/dashboard"

          find(".qa-dashboard-topic-list-create-topic").click

          expect(page).to have_css(".w-topic-type-selection-modal")
        end
      end

      context "when the topic list is rendered" do
        fab!(:hot_topic) do
          Fabricate(
            :topic,
            category: category,
            title: "A hot topic, the first in the hot topic list",
            bumped_at: 1.day.ago,
            created_at: 2.days.ago,
          )
        end
        fab!(:hot_topic_score) { TopicHotScore.create!(topic: hot_topic, score: 10.0) }

        it "switches between latest and hot topics when the filter buttons are clicked" do
          hot_topic_score

          visit "/zlb-community/c/#{category.id}/dashboard"

          expect(page).to have_css(
            ".qa-dashboard-topic-list .topic-list-item:first-child .main-link",
            text: "This topic shows up in the topic list",
          )

          find(".qa-dashboard-topic-list-filter-hot").click

          expect(page).to have_css(
            ".qa-dashboard-topic-list .topic-list-item:first-child .main-link",
            text: "A hot topic, the first in the hot topic list",
          )

          find(".qa-dashboard-topic-list-filter-latest").click

          expect(page).to have_css(
            ".qa-dashboard-topic-list .topic-list-item:first-child .main-link",
            text: "This topic shows up in the topic list",
          )
        end
      end

      context "when the user has no rights to create topics" do
        fab!(:user)

        it "does not show the create topic button" do
          visit "/zlb-community/c/#{category.id}/dashboard"

          expect(page).to have_link("Forum", href: category.url)
          expect(page).to have_css(".qa-dashboard-topic-list .topic-list-item")

          expect(page).to have_no_css(".qa-dashboard-topic-list-create-topic")
        end
      end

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

    context "when discourse post event is enabled" do
      before do
        SiteSetting.discourse_post_event_enabled = true
        enable_events_plugin(true)
        group.add(user)
        sign_in(user)
      end

      it "renders the upcoming events card" do
        visit "/zlb-community/c/#{category.id}/dashboard"
        expect(page).to have_css(".w-community-upcoming-events", text: "Events")
        expect(page).to have_css(".w-community-upcoming-events[data-loaded='true']")
        expect(page).to have_css(
          ".w-community-no-upcoming-events",
          text: "At the moment there are no upcoming events planned.",
        )
      end

      context "when there are upcoming events" do
        def create_event(
          category,
          title,
          starts_at: 1.day.from_now,
          ends_at: 2.days.from_now,
          event_name: nil
        )
          topic = Fabricate(:topic, user:, category:, title:)
          post = Fabricate(:post, user:, topic:)
          event =
            Fabricate(
              :event,
              post:,
              original_starts_at: starts_at,
              original_ends_at: ends_at,
              name: event_name,
            )
          topic.id
        end

        it "renders the upcoming events card" do
          book_discussion_topic_id =
            create_event(
              category,
              "Book Discussion for newcomers",
              starts_at: 1.hour.ago,
              ends_at: 1.hour.from_now,
            )
          subcategory = Fabricate(:category, parent_category: category)
          create_event(
            subcategory,
            "Movie Night: Tausendschönchen",
            starts_at: 2.days.from_now,
            event_name: "Let's watch Tausendschönchen",
          )
          other_category = Fabricate(:category)
          create_event(other_category, "Game Night: Mensch ärgere Dich nicht")

          visit "/zlb-community/c/#{category.id}/dashboard"
          expect(page).to have_css(".w-community-upcoming-events", text: "Events")
          expect(page).to have_css(".w-community-upcoming-events[data-loaded='true']")
          expect(page).to have_css(".w-community-upcoming-events-list li", count: 2)
          # ongoing event
          expect(page).to have_css(
            ".w-community-upcoming-events-list li a",
            text: "Book Discussion for newcomers",
          )
          # upcoming event
          expect(page).to have_css(
            ".w-community-upcoming-events-list li a",
            text: "Let's watch Tausendschönchen",
          )
          # non community event
          expect(page).to have_no_css(
            ".w-community-upcoming-events-list li a",
            text: "Game Night: Mensch ärgere Dich nicht",
          )

          within(".w-community-upcoming-events-list") do
            click_link "Book Discussion for newcomers", exact: true
          end

          expect(page).to have_current_path(
            "/t/book-discussion-for-newcomers/#{book_discussion_topic_id}",
          )
        end
      end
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
