# frozen_string_literal: true

RSpec.describe "Community Sidebar" do
  fab!(:group)
  fab!(:category)

  let(:community) do
    category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = group.id
    category.save_custom_fields
    ZlbCommunity::CategoryCommunityGroup.create!(category: category, group: group)
  end

  def expect_sidebar_restricted
    expect(page).to have_css("[data-section-name='community-nav']")
    expect(page).to have_css("[data-section-name='forum']")
    %w[community categories].each do |item|
      expect(page).not_to have_css("[data-section-name='#{item}']")
    end
  end

  def expect_sidebar_not_restricted
    expect(page).not_to have_css("[data-section-name='forum']")
    expect(page).not_to have_css("[data-section-name='community-nav']")
    %w[community categories].each do |item|
      expect(page).to have_css("[data-section-name='#{item}']")
    end
  end

  before { community }

  context "with zlb_community plugin enabled" do
    before { enable_current_plugin }

    context "for a community member" do
      fab!(:user)

      before do
        group.add(user)
        sign_in(user)
      end

      it "shows community sidebar when on community category page" do
        visit "/c/#{category.id}"
        expect_sidebar_restricted
      end

      it "keeps the forum in place while the moderation count refreshes" do
        SiteSetting.enable_category_group_moderation = true
        moderators = Fabricate(:group)
        moderators.add(user)
        CategoryModerationGroup.create!(group: moderators, category:)
        Fabricate(:reviewable_queued_post_topic, category:)

        link = "[data-link-name='group-moderator-review-#{category.id}']"
        forum = "[data-section-name='forum']"
        top = nil
        PageObjects::CDP
          .new
          .with_paused_request(%r{/c/#{category.id}/review-status\.json}) do |request|
            # Capybara's visit waits for all requests, including the paused one.
            page.driver.with_playwright_page do |tab|
              tab.goto(URI.join(page.current_url, category.url).to_s)
            end
            expect(page).to have_css(link, text: "1")
            request.wait
            top = find(forum).rect.fetch("y")
            Fabricate(:reviewable_queued_post_topic, category:)
            request.resume
          end

        expect(page).to have_css(link, text: "2")
        expect(find(forum).rect.fetch("y")).to eq(top)
      end

      it "shows community sidebar when on community subcategory page" do
        sub_category = Fabricate(:category, parent_category_id: category.id)

        visit "/c/#{sub_category.id}"
        expect_sidebar_restricted
      end

      it "shows community sidebar when on group show page" do
        visit "/g/#{group.name}"
        expect_sidebar_restricted
      end

      it "shows community sidebar when on community topic show page" do
        topic = Fabricate(:topic_with_op, category:)

        visit "/t/#{topic.id}"
        expect_sidebar_restricted
      end

      it "shows community sidebar when on community subcategory topic show page" do
        sub_category = Fabricate(:category, parent_category_id: category.id)
        topic = Fabricate(:topic_with_op, category: sub_category)

        visit "/t/#{topic.id}"
        expect_sidebar_restricted
      end

      it "shows community sidebar when on user settings page" do
        visit "/u/#{user.username}"
        expect_sidebar_restricted
      end

      it "shows community sidebar on any page" do
        random_category = Fabricate(:category)
        visit "/c/#{random_category.id}"

        expect_sidebar_restricted
      end

      it "hides forum subcategories when collapsing the forum section" do
        sub_category = Fabricate(:category, parent_category_id: category.id, name: "Book Club")

        visit "/c/#{category.id}"

        expect(page).to have_css("[data-section-name='forum']")

        expect(page).to have_link("Book Club", href: sub_category.url)

        find("[data-section-name='forum'] .sidebar-section-header").click

        expect(page).not_to have_link("Book Club", href: sub_category.url)
      end

      it "navigates to the community category from the forum section action" do
        visit "/zlb-community/c/#{category.id}/dashboard"

        find("[data-section-name='forum'] .sidebar-section-header-button").click

        expect(page).to have_current_path(category.url)
      end

      context "with general nav category" do
        before do
          # usually this would be a different category, but for testing purposes we use the same one
          SiteSetting.zlb_community_nav_category = category.id
        end

        it "orders the sidebar sections" do
          visit "/zlb-community/c/#{category.id}/dashboard"
          expect(all(".sidebar-section").map { |l| l["data-section-name"] }).to eq(
            %w[community-nav forum general-nav],
          )
        end
      end
    end

    context "for a staff user" do
      fab!(:admin)

      before { sign_in(admin) }

      it "shows community sidebar when on community category page" do
        visit "/c/#{category.id}"
        expect_sidebar_restricted
      end

      it "shows community sidebar when on community subcategory page" do
        sub_category = Fabricate(:category, parent_category_id: category.id)

        visit "/c/#{sub_category.id}"
        expect_sidebar_restricted
      end

      it "shows community sidebar when on group show page" do
        visit "/g/#{group.name}"
        expect_sidebar_restricted
      end

      it "shows community sidebar when on community topic show page" do
        topic = Fabricate(:topic_with_op, category:)

        visit "/t/#{topic.id}"
        expect_sidebar_restricted
      end

      it "shows community sidebar when on community subcategory topic show page" do
        sub_category = Fabricate(:category, parent_category_id: category.id)
        topic = Fabricate(:topic_with_op, category: sub_category)

        visit "/t/#{topic.id}"
        expect_sidebar_restricted
      end

      it "shows main sidebar when on user settings page" do
        visit "/u/#{admin.username}"
        expect_sidebar_not_restricted
      end

      it "shows community sidebar on any non community page" do
        random_category = Fabricate(:category)
        visit "/c/#{random_category.id}"

        expect_sidebar_not_restricted
      end
    end
  end

  context "with zlb_community plugin disabled" do
    context "for a community member" do
      fab!(:user)

      before do
        group.add(user)
        sign_in(user)
      end

      it "does not show the community sidebar" do
        visit "/c/#{category.id}"
        expect_sidebar_not_restricted
      end
    end
  end
end
