# frozen_string_literal: true

require_relative "../support/preload_helpers"

RSpec.describe ZlbCommunity::DashboardController do
  include ZlbCommunity::PreloadHelpers
  fab!(:group) { Fabricate(:group, name: "drums-lover-group", full_name: nil) }
  fab!(:category, :category_with_definition)

  before do
    SiteSetting.zlb_community_enabled = true
    ZlbCommunity::CategoryCommunityGroup.create!(category:, group:)
  end

  describe "GET /zlb-community/c/:category_id/dashboard.json" do
    it "returns 301 for a non signed in user" do
      get "/zlb-community/c/#{category.id}/dashboard.json"
      expect(response.status).to eq(403)
    end

    context "with a regular user" do
      fab!(:user)

      it "returns 403 for a user not in the community group" do
        sign_in(user)
        get "/zlb-community/c/#{category.id}/dashboard.json"
        expect(response.status).to eq(403)
      end

      it "returns 200 for a community group member" do
        group.add(user)
        sign_in(user)

        get "/zlb-community/c/#{category.id}/dashboard.json"
        expect(response.status).to eq(200)
        expect(response.parsed_body["community"]["category"]).to eq(
          { "id" => category.id, "slug" => category.slug },
        )
        expect(response.parsed_body["community"]["name"]).to eq("drums-lover-group")

        topic = response.parsed_body["pinned_topic_list"]["topic_list"]["topics"].first
        expect(topic["id"]).to eq(category.topic.id)
        expect(topic["posters"]).to all(include("user_id"))

        expect(response.parsed_body["pinned_topic_list"]["users"]).to all(
          include("id", "username", "avatar_template"),
        )
      end

      it "returns the nine most popular subcategories visible to the community member" do
        subcategories =
          Array.new(11) { Fabricate(:category, parent_category: category, post_count: _1) }
        Fabricate(
          :private_category,
          parent_category: category,
          group: Fabricate(:group),
          post_count: 100,
        )
        visible_child =
          Fabricate(:private_category, parent_category: category, group:, post_count: 99)

        group.add(user)
        sign_in(user)

        get "/zlb-community/c/#{category.id}/dashboard.json"

        expect(response.status).to eq(200)
        subcategory_ids = response.parsed_body["subcategories"].map { _1["id"] }
        expect(subcategory_ids.length).to eq(9)
        expect(subcategory_ids).to eq([visible_child.id, *subcategories.reverse.first(8).map(&:id)])
      end

      context "when the group has a full name" do
        fab!(:group) { Fabricate(:group, name: "something_else", full_name: "Drum Lovers Group") }

        it "uses the full name as community name" do
          group.add(user)
          sign_in(user)

          get "/zlb-community/c/#{category.id}/dashboard.json"
          expect(response.status).to eq(200)
          expect(response.parsed_body["community"]["name"]).to eq("Drum Lovers Group")
        end
      end

      context "when the group has a bio" do
        fab!(:group) do
          Fabricate(
            :group,
            name: "something_else",
            full_name: "Drum Lovers Group",
            bio_raw: "Welcome to the **drum** community :drum:",
          )
        end

        it "returns the bio excerpt as the community description" do
          group.add(user)
          sign_in(user)

          get "/zlb-community/c/#{category.id}/dashboard.json"

          expect(response.status).to eq(200)
          expect(response.parsed_body["community"]["description"]).to include(
            "Welcome to the drum community",
          )
          expect(response.parsed_body["community"]["description"]).to include('class="emoji"')
        end
      end
    end

    context "with an admin user" do
      fab!(:staff_user, :admin)

      before { sign_in(staff_user) }

      it "returns 200 for admins" do
        get "/zlb-community/c/#{category.id}/dashboard.json"
        expect(response.status).to eq(200)
      end

      it "returns 404 for a nonexistent category" do
        get "/zlb-community/c/999999/dashboard.json"
        expect(response.status).to eq(404)
      end

      it "returns 404 for a category without a community group" do
        category_without_group = Fabricate(:category)
        get "/zlb-community/c/#{category_without_group.id}/dashboard.json"
        expect(response.status).to eq(404)
      end
    end

    context "with a moderator user" do
      fab!(:staff_user, :moderator)

      it "returns 200 for moderators" do
        sign_in(staff_user)

        get "/zlb-community/c/#{category.id}/dashboard.json"
        expect(response.status).to eq(200)
      end
    end

    context "with a private category" do
      fab!(:user)

      context "when permission group is the community group" do
        fab!(:category) { Fabricate(:private_category_with_definition, group:) }

        it "returns 200 for user with access" do
          # User still also needs to be a community member
          group.add(user)
          sign_in(user)

          get "/zlb-community/c/#{category.id}/dashboard.json"
          expect(response.status).to eq(200)
          expect(response.parsed_body["community"]["category"]).to eq(
            { "id" => category.id, "slug" => category.slug },
          )
        end
      end

      context "when permission group is a different group" do
        fab!(:category) { Fabricate(:private_category, group: Fabricate(:group)) }

        it "returns 403" do
          # User still also needs to be a community member
          group.add(user)
          sign_in(user)

          get "/zlb-community/c/#{category.id}/dashboard.json"
          expect(response.status).to eq(403)
        end
      end
    end
  end

  describe "GET /zlb-community/c/:category_id/dashboard.html" do
    fab!(:user)

    before do
      group.add(user)
      sign_in(user)
    end

    it "stores preloaded category" do
      get "/zlb-community/c/#{category.id}/dashboard.html"
      expect(response.status).to eq(200)

      dashboard_store = JSON.parse(preloaded_json["zlb-community-dashboard"])
      expect(dashboard_store["community"]["category"]).to eq(
        { "id" => category.id, "slug" => category.slug },
      )
      expect(dashboard_store["community"]["name"]).to eq("drums-lover-group")

      expect(dashboard_store["pinned_topic_list"]["users"]).to all(
        include("id", "username", "avatar_template"),
      )
    end

    context "when the group has a full name" do
      fab!(:group) { Fabricate(:group, name: "something_else", full_name: "Drum Lovers Group") }

      it "uses the full name for the community name" do
        get "/zlb-community/c/#{category.id}/dashboard.html"
        expect(response.status).to eq(200)

        dashboard_store = JSON.parse(preloaded_json["zlb-community-dashboard"])
        expect(dashboard_store["community"]["category"]).to eq(
          { "id" => category.id, "slug" => category.slug },
        )
        expect(dashboard_store["community"]["name"]).to eq("Drum Lovers Group")
      end
    end
  end
end
