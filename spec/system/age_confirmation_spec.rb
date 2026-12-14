# frozen_string_literal: true
require "rails_helper"

RSpec.describe "Adds an age-confirmation" do
  let(:invite) { Fabricate(:invite, email: nil, email_token: nil) }

  let(:invite_form) { PageObjects::Pages::InviteForm.new }
  let(:signup_page) { PageObjects::Pages::Signup.new }
  let(:enabled) { true }

  before do
    Jobs.run_immediately!
    SiteSetting.enable_local_logins_via_code = false
    SiteSetting.zlb_community_enabled = enabled
  end

  it "adds the age-check to the invite form" do
    invite_form.open(invite.invite_key)

    find("#new-account-email").fill_in(with: "invitee@example.com")
    invite_form.fill_username("invitee")
    invite_form.fill_password("Supersecurepassword-")

    expect(page).to have_content("I confirm that I am at least 18 years old")

    button = find(".invitation-cta__accept.btn-primary")
    expect(button).to be_disabled

    check("I confirm that I am at least 18 years old")

    expect(page).not_to have_selector("button[disabled].invitation-cta__accept.btn-primary")

    expect(invite_form).to have_valid_fields

    invite_form.click_create_account

    expect(page).to have_content(I18n.t("js.invites.welcome_to", site_name: SiteSetting.title))
    expect(page).to have_content("We sent an activation mail")
  end

  it "adds the age-check to the registration" do
    signup_page
      .open
      .fill_email("john@test.com")
      .fill_username("john")
      .fill_password("supersecurepassword")

    button = find(".signup-fullpage .btn-primary")
    expect(button).to be_disabled

    check("I confirm that I am at least 18 years old")

    expect(page).not_to have_selector(".signup-fullpage button[disabled].btn-primary")

    expect(signup_page).to have_valid_fields

    signup_page.click_create_account
    expect(page).to have_current_path("/u/account-created")
  end

  context "when the plugin is disabled" do
    let(:enabled) { false }

    it "does not render checkboxes" do
      signup_page.open
      expect(page).not_to have_content "I confirm that I am at least 18 years old"

      invite_form.open(invite.invite_key)
      expect(page).not_to have_content "I confirm that I am at least 18 years old"
    end
  end
end
