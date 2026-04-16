# frozen_string_literal: true

RSpec.describe ZlbCommunity::DashboardController do
  fab!(:group)
  fab!(:category)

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
        expect(response.parsed_body["category"]["id"]).to eq(category.id)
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
  end
end
