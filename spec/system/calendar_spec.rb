# frozen_string_literal: true

require_relative "../support/event_helpers"

RSpec.describe "Community Calendar" do
  include ZlbCommunity::EventHelpers

  fab!(:group)
  fab!(:user)
  fab!(:category)
  let(:community) { ZlbCommunity::CategoryCommunityGroup.create!(category: category, group: group) }

  shared_examples "renders the community calendar" do
    it "renders the calendar" do
      visit "/zlb-community/c/#{category.id}/calendar"
      expect(page).to have_css("h1", text: "CALENDAR")
      expect(page).to have_css(".fc")

      expect(page).to have_css("[data-list-item-name='community-calendar']", text: "Calendar")
    end
  end

  shared_examples "does not render the community calendar" do
    it "shows not found instead of the calendar" do
      expect(page).to have_no_css("[data-list-item-name='community-calendar']", text: "Calendar")

      visit "/zlb-community/c/#{category.id}/calendar"
      expect(page).to have_css(".page-not-found, .not-found-container")
    end
  end

  shared_examples "only displays community events" do
    def create_event(category, title)
      topic = Fabricate(:topic, user:, category:, title:)
      post = Fabricate(:post, user:, topic:)
      event = Fabricate(:event, post:, original_starts_at: 1.day.from_now)
    end

    let(:sub_category) { Fabricate(:category, parent_category_id: category.id) }
    let(:other_category) { Fabricate(:category) }

    before do
      create_event(category, "Community event")
      create_event(sub_category, "Subcategory event")
      create_event(other_category, "Other category event")
    end

    it "only shows events of the community" do
      visit "/zlb-community/c/#{category.id}/calendar"

      expect(page).to have_css(".fc-event-title", text: "Community event")
      expect(page).to have_css(".fc-event-title", text: "Subcategory event")
      expect(page).to have_no_css(".fc-event-title", text: "Other category event")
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

      include_examples "does not render the community calendar"

      context "when discourse calender is enabled" do
        before { enable_events_plugin(true) }

        include_examples "does not render the community calendar"

        context "when discourse post event is enabled" do
          before { SiteSetting.discourse_post_event_enabled = true }

          include_examples "renders the community calendar"
          include_examples "only displays community events"

          context "for a non community category" do
            let(:community) { nil }

            include_examples "does not render the community calendar"
          end
        end
      end
    end

    context "for staff users" do
      fab!(:user) { Fabricate(:user, admin: true) }

      before do
        enable_events_plugin(true)
        SiteSetting.discourse_post_event_enabled = true
        sign_in(user)
      end

      include_examples "renders the community calendar"
      include_examples "only displays community events"
    end

    context "for a non community user" do
      before do
        enable_events_plugin(true)
        SiteSetting.discourse_post_event_enabled = true
        sign_in(user)
      end

      include_examples "does not render the community calendar"
    end
  end

  context "with zlb_community plugin disabled" do
    before do
      enable_events_plugin(true)
      SiteSetting.discourse_post_event_enabled = true
    end

    context "for a community member" do
      before do
        group.add(user)
        sign_in(user)
      end

      include_examples "does not render the community calendar"
    end
  end
end
