# frozen_string_literal: true
require "rails_helper"
RSpec.describe InvitesController do
  let(:invite) { Fabricate(:invite, groups: [group]) }
  let(:group) { Fabricate(:group) }
  let(:category) { Fabricate(:category) }

  describe "#show" do
    context "when it is an invite into a commmunity group" do
      before { ZlbCommunity::CategoryCommunityGroup.create!(category:, group:) }
      it "has data about the communities" do
        get "/invites/#{invite.invite_key}"
        expect(response.status).to eq(200)

        expect(response.body).to have_tag("div#data-preloaded") do |element|
          json = JSON.parse(element.current_scope.attribute("data-preloaded").value)
          community_info = JSON.parse(json["invite_communities"])
          expect(community_info).to eq [{ "id" => category.id, "name" => category.name }]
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
end
