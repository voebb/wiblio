# frozen_string_literal: true

RSpec.describe "Community Members" do
  let(:group) { Fabricate(:group, name: "drum-lovers-group") }
  fab!(:other_group, :group)
  let(:user) { Fabricate(:user, username: "jakethedog") }
  let(:other_user) { Fabricate(:user, username: "iceking") }
  let(:another_user) { Fabricate(:user, username: "hotdogprincess") }
  fab!(:category, :category_with_definition)
  let(:community) do
    ZlbCommunity::CategoryCommunityGroup.create!(category:, group:)
    category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = group.id
    category.save
  end

  before do
    enable_current_plugin
    community
    group.add(user)
    group.add(other_user)
    other_group.add(another_user)
    sign_in(user)
  end

  it "allows to see the members of the group" do
    visit "/zlb-community/c/#{category.id}/dashboard"
    click_on "Members"

    # shows header
    expect(page).to have_css(".qa-header-title", text: "MEMBERS")

    # Shows the group details
    page.find(".group-details-container") do |container|
      expect(page).to have_text("drum-lovers-group")
    end

    # Does not show group switch or navigation
    expect(page).not_to have_css(".user-primary-navigation")

    # Does not show group management
    expect(page).not_to have_css(".group-members-manage")

    # Lists members of the group only
    expect(page).to have_text("jakethedog")
    expect(page).to have_text("iceking")
    expect(page).not_to have_text("hotdogprincess")

    # Allows to filter members
    expect(page).to have_css(".group-username-filter")
  end

  context "when the user is a group owner" do
    before { group.add_owner(user) }

    it "allows to see the members of the group" do
      visit "/zlb-community/c/#{category.id}/dashboard"
      click_on "Members"

      # Shows the group details
      page.find(".group-details-container") do |container|
        expect(page).to have_text("drum-lovers-group")
      end

      # Shows group switch and navigation
      expect(page).to have_css(".user-primary-navigation")

      # Shows group management
      expect(page).to have_css(".group-members-manage")
      expect(page).to have_css(".group-members-add")
      expect(page).not_to have_css(".group-members-invite")

      # Lists members of the group only
      expect(page).to have_text("jakethedog")
      expect(page).to have_text("iceking")
      expect(page).not_to have_text("hotdogprincess")

      # Allows to filter members
      expect(page).to have_css(".group-username-filter")
    end

    context "when invite_allowed_groups is enabled for group owner" do
      it "allows to invite users" do
        SiteSetting.invite_allowed_groups = "#{group.id}"
        visit "/zlb-community/c/#{category.id}/dashboard"
        click_on "Members"
        expect(page).to have_css(".group-members-invite")
      end
    end
  end

  context "when the user is a moderator" do
    let(:user) { Fabricate(:moderator, username: "jakethedog") }

    it "allows to see the members of the group" do
      visit "/zlb-community/c/#{category.id}/dashboard"
      click_on "Members"

      # Shows the group details
      page.find(".group-details-container") do |container|
        expect(page).to have_text("drum-lovers-group")
      end

      # Shows group switch and navigation
      expect(page).to have_css(".user-primary-navigation")

      # Does not show group management
      expect(page).not_to have_css(".group-members-manage")

      # Lists members of the group only
      expect(page).to have_text("jakethedog")
      expect(page).to have_text("iceking")
      expect(page).not_to have_text("hotdogprincess")

      # Allows to filter members
      expect(page).to have_css(".group-username-filter")
    end
  end

  context "when the user is an admin" do
    let(:user) { Fabricate(:admin, username: "jakethedog") }

    it "allows to see the members of the group" do
      visit "/zlb-community/c/#{category.id}/dashboard"
      click_on "Members"

      # Shows the group details
      page.find(".group-details-container") do |container|
        expect(page).to have_text("drum-lovers-group")
      end

      # Shows group switch and navigation
      expect(page).to have_css(".user-primary-navigation")

      # Shows group management
      expect(page).to have_css(".group-members-manage")
      expect(page).to have_css(".group-members-add")
      expect(page).to have_css(".group-members-invite")

      # Lists members of the group only
      expect(page).to have_text("jakethedog")
      expect(page).to have_text("iceking")
      expect(page).not_to have_text("hotdogprincess")

      # Allows to filter members
      expect(page).to have_css(".group-username-filter")
    end
  end
end
