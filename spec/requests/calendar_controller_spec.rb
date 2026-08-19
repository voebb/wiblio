# frozen_string_literal: true

require_relative "../support/event_helpers"

RSpec.describe ZlbCommunity::CalendarController do
  include ZlbCommunity::EventHelpers

  fab!(:group)
  fab!(:category)
  let(:discourse_post_event_enabled) { true }
  let(:zlb_community_enabled) { true }

  before do
    SiteSetting.zlb_community_enabled = zlb_community_enabled
    enable_events_plugin(true)
    SiteSetting.discourse_post_event_enabled = discourse_post_event_enabled
    ZlbCommunity::CategoryCommunityGroup.create!(category:, group:)
  end

  describe "GET /zlb-community/c/:category_id/calendar.json" do
    it "returns 403 for a non signed in user" do
      get "/zlb-community/c/#{category.id}/calendar.json"
      expect(response.status).to eq(403)
    end

    context "with a regular user" do
      fab!(:user)

      it "returns 403 for a user not in the community group" do
        sign_in(user)
        get "/zlb-community/c/#{category.id}/calendar.json"
        expect(response.status).to eq(403)
      end

      it "returns 200 for a community group member" do
        group.add(user)
        sign_in(user)

        get "/zlb-community/c/#{category.id}/calendar.json"
        expect(response.status).to eq(200)
        expect(response.parsed_body["category"]).to eq({ "id" => category.id })
      end
    end

    context "with an admin user" do
      fab!(:staff_user, :admin)

      before { sign_in(staff_user) }

      it "returns 200 for admins" do
        get "/zlb-community/c/#{category.id}/calendar.json"
        expect(response.status).to eq(200)
      end

      it "returns 404 for a nonexistent category" do
        get "/zlb-community/c/999999/calendar.json"
        expect(response.status).to eq(404)
      end

      it "returns 404 for a category without a community group" do
        category_without_group = Fabricate(:category)
        get "/zlb-community/c/#{category_without_group.id}/calendar.json"
        expect(response.status).to eq(404)
      end
    end

    context "with a moderator user" do
      fab!(:staff_user, :moderator)

      it "returns 200 for moderators" do
        sign_in(staff_user)

        get "/zlb-community/c/#{category.id}/calendar.json"
        expect(response.status).to eq(200)
      end
    end

    context "with a private category" do
      fab!(:user)

      context "when permission group is the community group" do
        fab!(:category) { Fabricate(:private_category, group:) }

        it "returns 200 for user with access" do
          group.add(user)
          sign_in(user)

          get "/zlb-community/c/#{category.id}/calendar.json"
          expect(response.status).to eq(200)
          expect(response.parsed_body["category"]).to eq({ "id" => category.id })
        end
      end

      context "when permission group is a different group" do
        fab!(:category) { Fabricate(:private_category, group: Fabricate(:group)) }

        it "returns 403" do
          group.add(user)
          sign_in(user)

          get "/zlb-community/c/#{category.id}/calendar.json"
          expect(response.status).to eq(403)
        end
      end
    end

    context "when calendar is disabled" do
      fab!(:staff_user, :admin)

      before do
        enable_events_plugin(false)
        sign_in(staff_user)
      end

      it "returns 404" do
        get "/zlb-community/c/#{category.id}/calendar.json"
        expect(response.status).to eq(404)
      end
    end

    context "when discourse post event is disabled" do
      fab!(:staff_user, :admin)
      let(:discourse_post_event_enabled) { false }

      before { sign_in(staff_user) }

      it "returns 404" do
        get "/zlb-community/c/#{category.id}/calendar.json"
        expect(response.status).to eq(404)
      end
    end

    context "when zlb community is disabled" do
      fab!(:staff_user, :admin)
      let(:zlb_community_enabled) { false }

      before { sign_in(staff_user) }

      it "returns 404" do
        get "/zlb-community/c/#{category.id}/calendar.json"
        expect(response.status).to eq(404)
      end
    end
  end
end
