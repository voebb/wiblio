# frozen_string_literal: true

RSpec.describe "Community Dashboard" do
  fab!(:group)
  fab!(:user)
  fab!(:category)

  before { ZlbCommunity::CategoryCommunityGroup.create!(category: category, group: group) }

  context "with zlb_community plugin enabled" do
    before { enable_current_plugin }

    context "for a community member" do
      before do
        group.add(user)
        sign_in(user)
      end

      it "renders the dashboard" do
        visit "/zlb-community/c/#{category.id}/dashboard"
        expect(page).to have_css("h1", text: category.name)
      end
    end

    context "for a non community user" do
      before { sign_in(user) }

      it "shows not found for a user not in the group" do
        visit "/zlb-community/c/#{category.id}/dashboard"
        expect(page).to have_css(".page-not-found, .not-found-container")
      end
    end
  end

  context "with zlb_community plugin disabled" do
    context "for a community member" do
      before do
        group.add(user)
        sign_in(user)
      end

      it "renders not found page" do
        visit "/zlb-community/c/#{category.id}/dashboard"
        expect(page).to have_css("h1", text: "Oops! That page doesn’t exist or is private.")
      end
    end
  end
end
