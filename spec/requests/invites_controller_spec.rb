# frozen_string_literal: true

require "rails_helper"

RSpec.describe InvitesController do
  fab!(:group)
  fab!(:category)

  before { SiteSetting.zlb_community_enabled = true }

  describe "#show" do
    let(:invite) { Fabricate(:invite, groups: [group]) }

    context "when it is an invite into a commmunity group" do
      before { ZlbCommunity::CategoryCommunityGroup.create!(category:, group:) }
      it "has data about the communities" do
        get "/invites/#{invite.invite_key}"
        expect(response.status).to eq(200)

        expect(response.body).to have_tag("div#data-preloaded") do |element|
          json = JSON.parse(element.current_scope.attribute("data-preloaded").value)
          community_info = JSON.parse(json["invite_communities"])
          expect(community_info).to eq [{ "category_id" => category.id, "name" => group.name }]
        end
      end

      context "when the group has a full name" do
        fab!(:group) { Fabricate(:group, name: "something_else", full_name: "Drum Lovers Group") }
        it "uses the full name as community name" do
          get "/invites/#{invite.invite_key}"
          expect(response.status).to eq(200)

          expect(response.body).to have_tag("div#data-preloaded") do |element|
            json = JSON.parse(element.current_scope.attribute("data-preloaded").value)
            community_info = JSON.parse(json["invite_communities"])
            expect(community_info).to eq [
                 { "category_id" => category.id, "name" => "Drum Lovers Group" },
               ]
          end
        end
      end
    end

    context "when it is a normal group invite" do
      it "has no community data" do
        get "/invites/#{invite.invite_key}"
        expect(response.status).to eq(200)

        expect(response.body).to have_tag("div#data-preloaded") do |element|
          json = JSON.parse(element.current_scope.attribute("data-preloaded").value)
          community_info = JSON.parse(json["invite_communities"])
          expect(community_info).to eq []
        end
      end
    end
    context "when the invite has no groups" do
      fab!(:invite)
      it "has no community data" do
        get "/invites/#{invite.invite_key}"
        expect(response.status).to eq(200)

        expect(response.body).to have_tag("div#data-preloaded") do |element|
          json = JSON.parse(element.current_scope.attribute("data-preloaded").value)
          community_info = JSON.parse(json["invite_communities"])
          expect(community_info).to eq []
        end
      end
    end
  end

  describe "#perform_accept_invitation" do
    fab!(:other_group, :group)
    fab!(:invite) { Fabricate(:invite, email: nil) }
    let(:params) do
      { email: "user@example.com", password: "supersecurepassword", username: "newuser" }
    end

    it "does not set a redirect path or destination URL" do
      put "/invites/show/#{invite.invite_key}.json", params: params

      expect(response.status).to eq(200)
      expect(response.parsed_body["redirect_to"]).to be(nil)
      expect(cookies["destination_url"]).to be(nil)
    end

    context "when the invite has groups" do
      fab!(:invite) { Fabricate(:invite, groups: [group, other_group]) }

      it "does not set a redirect path or destination URL" do
        put "/invites/show/#{invite.invite_key}.json", params: params

        expect(response.status).to eq(200)
        expect(response.parsed_body["redirect_to"]).to be(nil)
        expect(cookies["destination_url"]).to be(nil)
      end

      context "when a group is a community group" do
        before { ZlbCommunity::CategoryCommunityGroup.create!(category:, group:) }

        it "sets the destination URL to the community welcome page" do
          put "/invites/show/#{invite.invite_key}.json", params: params

          expect(response.status).to eq(200)
          expect(response.parsed_body["redirect_to"]).to be(nil)
          expect(cookies["destination_url"]).to eq("/zlb-community/c/#{category.id}/welcome")
        end
      end
    end

    context "when it is a normal group invite" do
      it "has no community data" do
        get "/invites/#{invite.invite_key}"
        expect(response.status).to eq(200)

        expect(response.body).to have_tag("div#data-preloaded") do |element|
          json = JSON.parse(element.current_scope.attribute("data-preloaded").value)
          community_info = JSON.parse(json["invite_communities"])
          expect(community_info).to eq []
        end
      end
    end

    context "when the invite has a group and topic" do
      fab!(:topic)
      fab!(:inviter, :user)
      fab!(:invite) { Invite.generate(inviter, group_ids: [group.id], topic: topic) }

      it "does not set a redirect path or destination URL" do
        put "/invites/show/#{invite.invite_key}.json", params: params

        expect(response.status).to eq(200)
        expect(cookies[:destination_url]).to eq("/t/#{topic.slug}/#{topic.id}")
        expect(response.parsed_body["redirect_to"]).to be(nil)
      end

      context "when the group is a community group" do
        before { ZlbCommunity::CategoryCommunityGroup.create!(category:, group:) }

        it "sets the destination URL to the community welcome page" do
          put "/invites/show/#{invite.invite_key}.json", params: params

          expect(response.status).to eq(200)
          expect(response.parsed_body["redirect_to"]).to be(nil)
          expect(cookies[:destination_url]).to eq("/zlb-community/c/#{category.id}/welcome")
        end
      end

      context "when the invite contains an email" do
        fab!(:invite) do
          Invite.generate(inviter, group_ids: [group.id], topic: topic, email: "user@example.com")
        end

        it "sets the redirect path to the topic" do
          put "/invites/show/#{invite.invite_key}.json", params: { email_token: invite.email_token }

          expect(response.status).to eq(200)
          expect(response.parsed_body["redirect_to"]).to eq("/t/#{topic.slug}/#{topic.id}")
        end

        context "when the group is a community group" do
          before { ZlbCommunity::CategoryCommunityGroup.create!(category:, group:) }

          it "sets the redirect path to the community welcome page" do
            put "/invites/show/#{invite.invite_key}.json",
                params: {
                  email_token: invite.email_token,
                }

            expect(response.status).to eq(200)
            expect(response.parsed_body["redirect_to"]).to eq(
              "/zlb-community/c/#{category.id}/welcome",
            )
          end
        end
      end
    end

    context "with an active user" do
      fab!(:user)

      before { sign_in(user) }

      it "sets redirect to root" do
        put "/invites/show/#{invite.invite_key}.json"

        expect(response.status).to eq(200)
        expect(response.parsed_body["redirect_to"]).to eq("/")
      end

      context "when the inviate has a group" do
        fab!(:invite) { Fabricate(:invite, email: nil, groups: [group]) }

        it "sets the redirect path to root" do
          put "/invites/show/#{invite.invite_key}.json"

          expect(response.status).to eq(200)
          expect(response.parsed_body["redirect_to"]).to eq("/")
        end

        context "when the group is a community group" do
          before { ZlbCommunity::CategoryCommunityGroup.create!(category:, group:) }

          it "sets the redirect path to the community welcome page" do
            put "/invites/show/#{invite.invite_key}.json"

            expect(response.status).to eq(200)
            expect(response.parsed_body["redirect_to"]).to eq(
              "/zlb-community/c/#{category.id}/welcome",
            )
          end

          context "when the user is aleady part of the group" do
            before { group.add(user) }

            it "still sets the redirect path to the community welcome page" do
              put "/invites/show/#{invite.invite_key}.json"

              expect(response.status).to eq(200)
              expect(response.parsed_body["redirect_to"]).to eq(
                "/zlb-community/c/#{category.id}/welcome",
              )
            end
          end
        end
      end
    end
  end
end
