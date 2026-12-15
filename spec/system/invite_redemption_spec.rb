# frozen_string_literal: true

RSpec.describe "Invite redemption" do
  fab!(:group)
  fab!(:category)
  fab!(:inviter, :admin)

  let(:invite_form) { PageObjects::Pages::ZlbCommunityInviteForm.new }

  before do
    SiteSetting.zlb_community_enabled = true
    ZlbCommunity::CategoryCommunityGroup.create!(category:, group:)
  end

  context "when redeeming an invite linked to a community group" do
    let(:invite) { Invite.generate(inviter, group_ids: [group.id]) }

    it "does not forward the user to a welcome page" do
      SiteSetting.enable_local_logins_via_code = false
      invite_form.open(invite.invite_key)
      invite_form.fill_email("user@example.com")
      invite_form.fill_username("newuser")
      invite_form.fill_password("supersecurepassword")
      invite_form.check_age_confirmation
      invite_form.click_create_account

      expect(page).to have_content(I18n.t("js.invites.welcome_to", site_name: SiteSetting.title))
      expect(page).to have_content("We sent an activation mail")
      expect(page).to have_current_path(/invites/)
    end
  end

  context "when redeeming a personalized invite to a community group" do
    let(:invite) { Invite.generate(inviter, group_ids: [group.id], email: "user@example.com") }

    it "forwards the user to the community welcome page" do
      SiteSetting.enable_local_logins_via_code = false
      invite_form.open("#{invite.invite_key}?t=#{invite.email_token}")
      invite_form.fill_username("newuser")
      invite_form.fill_password("supersecurepassword")
      invite_form.check_age_confirmation
      invite_form.click_create_account

      expect(page).to have_css("h1", text: "YOU ARE IN!")
      expect(page).to have_current_path("/zlb-community/c/#{category.id}/welcome")
    end
  end

  context "with an active user redeeming an invite to a community group" do
    fab!(:user)
    let(:invite) { Invite.generate(inviter, group_ids: [group.id]) }

    before { sign_in(user) }

    it "forwards the user to the community welcome page" do
      invite_form.open(invite.invite_key)
      page.click_on("Accept Invitation")

      expect(page).to have_css("h1", text: "YOU ARE IN!")
      expect(page).to have_current_path("/zlb-community/c/#{category.id}/welcome")
    end
  end

  context "with an active user redeeming a topic-invite to a community group" do
    fab!(:user)
    fab!(:topic)
    let(:invite) { Invite.generate(inviter, topic:, group_ids: [group.id]) }

    before { sign_in(user) }

    it "forwards the user to the community welcome page" do
      invite_form.open(invite.invite_key)
      page.click_on("Accept Invitation")

      expect(page).to have_css("h1", text: "YOU ARE IN!")
      expect(page).to have_current_path("/zlb-community/c/#{category.id}/welcome")
    end
  end

  context "with an active user redeeming a topic-invite to a group" do
    fab!(:user)
    fab!(:topic, :topic_with_op)
    fab!(:other_group, :group)
    let(:invite) { Invite.generate(inviter, topic:, group_ids: [other_group.id]) }

    before { sign_in(user) }

    it "forwards the user to the topic" do
      invite_form.open(invite.invite_key)
      page.click_on("Accept Invitation")

      expect(page).to have_css("h1", text: "This is a test topic")
      expect(page).to have_current_path("/t/#{topic.slug}/#{topic.id}")
    end
  end
end
