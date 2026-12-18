# frozen_string_literal: true

RSpec.describe SessionController do
  describe "#verify_login_code" do
    fab!(:group)
    fab!(:category)
    fab!(:topic)
    fab!(:inviter, :admin)
    fab!(:invite) do
      Invite.generate(inviter, email: "invited@example.com", group_ids: [group.id], topic:)
    end

    let(:verification_params) do
      # Discourse #47967 renamed the request field to keep login codes out of logs.
      code_param =
        described_class.private_method_defined?(:login_code_service_params) ? :login_code : :code
      {
        code_param => EmailLoginCode.generate!(email: invite.email).code,
        :invite_key => invite.invite_key,
      }
    end

    before do
      if !defined?(Invite::RedeemWithEmailCode)
        skip "The core does not support email-code invitations"
      end
      SiteSetting.zlb_community_enabled = true
      SiteSetting.enable_local_logins_via_email = true
      SiteSetting.enable_local_logins_via_code = true
    end

    it "takes a new community member to the welcome page after verifying their code" do
      ZlbCommunity::CategoryCommunityGroup.create!(category:, group:)

      post "/session/login-code/verify.json",
           params: verification_params.merge(username: "invited-person")

      expect(response.status).to eq(200)
      expect(response.parsed_body).to include(
        "account_created" => true,
        "redirect_url" => "/zlb-community/c/#{category.id}/welcome",
      )
      expect(group.users).to include(User.find_by!(username: "invited-person"))
    end

    it "takes an existing account to the community welcome page after verifying their code" do
      ZlbCommunity::CategoryCommunityGroup.create!(category:, group:)
      member = Fabricate(:user, email: invite.email)

      post "/session/login-code/verify.json", params: verification_params

      expect(response.status).to eq(200)
      expect(response.parsed_body["redirect_url"]).to eq("/zlb-community/c/#{category.id}/welcome")
      expect(group.users).to include(member)
    end

    it "takes a non-community invitee to the invited topic" do
      post "/session/login-code/verify.json",
           params: verification_params.merge(username: "invited-person")

      expect(response.status).to eq(200)
      expect(response.parsed_body["redirect_url"]).to eq(topic.relative_url)
    end
  end
end
