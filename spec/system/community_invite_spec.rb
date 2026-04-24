# frozen_string_literal: true
require "rails_helper"

RSpec.describe "Inviting into a community" do
  let(:invite) { Fabricate(:invite, email: nil, email_token: nil) }

  let(:invite_form) { PageObjects::Pages::InviteForm.new }
  let(:enabled) { true }

  before { SiteSetting.zlb_community_enabled = enabled }

  it "adds the welcome text" do
    invite_form.open(invite.invite_key)

    expect(page).to have_content(
      "Welcome to wiblio. Your platform for exchange and collaboration – provided by your public libraries of Berlin",
    )
  end

  context "when disabled" do
    let(:enabled) { false }

    it "doesn't add the welcome text" do
      invite_form.open(invite.invite_key)

      expect(page).not_to have_content(
        "Welcome to wiblio. Your platform for exchange and collaboration – provided by your public libraries of Berlin",
      )
    end
  end

  context "when there is a community group linked to the invite" do
    fab!(:group) { Fabricate(:group, name: "drums-lover-group", full_name: nil) }
    fab!(:category)

    before do
      ::ZlbCommunity::CategoryCommunityGroup.create(category:, group:)
      Fabricate(:invited_group, invite:, group:)
    end

    it "adds the welcome text and the community name" do
      invite_form.open(invite.invite_key)
      expect(page).to have_content(
        "Welcome to wiblio. Your platform for exchange and collaboration – provided by your public libraries of Berlin",
      )

      expect(page).to have_content("Your Community: drums-lover-group")
    end

    context "when the group has a full name" do
      fab!(:group) { Fabricate(:group, name: "something_else", full_name: "Drum Lovers Group") }

      it "uses the full name as community name" do
        invite_form.open(invite.invite_key)

        expect(page).to have_content("Your Community: Drum Lovers Group")
      end
    end
  end

  context "when there is a normal group linked to the invite" do
    fab!(:group)
    fab!(:category)

    before { Fabricate(:invited_group, invite:, group:) }

    it "only adds the welcome text" do
      invite_form.open(invite.invite_key)
      expect(page).to have_content(
        "Welcome to wiblio. Your platform for exchange and collaboration – provided by your public libraries of Berlin",
      )

      expect(page).not_to have_content("Your Community: #{category.name}")
    end
  end
end
