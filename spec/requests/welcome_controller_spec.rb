# frozen_string_literal: true

RSpec.describe ZlbCommunity::WelcomeController do
  fab!(:group) { Fabricate(:group, name: "drums-lover-group", full_name: nil) }
  fab!(:category)

  before do
    SiteSetting.zlb_community_enabled = true
    ZlbCommunity::CategoryCommunityGroup.create!(category:, group:)
  end

  describe "GET /zlb-community/c/:category_id/welcome.json" do
    it "returns 403 for a non signed in user" do
      get "/zlb-community/c/#{category.id}/welcome.json"
      expect(response.status).to eq(403)
    end

    context "with a regular user" do
      fab!(:user)

      it "returns 403 for a user not in the community group" do
        sign_in(user)
        get "/zlb-community/c/#{category.id}/welcome.json"
        expect(response.status).to eq(403)
      end

      it "returns 200 for a community group member" do
        group.add(user)
        sign_in(user)

        get "/zlb-community/c/#{category.id}/welcome.json"
        expect(response.status).to eq(200)
        expect(response.parsed_body["community"]).to eq(
          { "category_id" => category.id, "name" => "drums-lover-group" },
        )
        expect(response.parsed_body["events"]).to eq([])
      end

      context "when the group has a full name" do
        fab!(:group) { Fabricate(:group, name: "something_else", full_name: "Drum Lovers Group") }
        it "uses the full name as community name" do
          group.add(user)
          sign_in(user)

          get "/zlb-community/c/#{category.id}/welcome.json"
          expect(response.status).to eq(200)
          expect(response.parsed_body["community"]).to eq(
            { "category_id" => category.id, "name" => "Drum Lovers Group" },
          )
        end
      end
    end

    context "with current events happening" do
      fab!(:user)
      fab!(:event)
      fab!(:other_event, :event)

      before do
        group.add(user)
        sign_in(user)
        allow(ZlbCommunity::CurrentCommunityEvents).to receive(:call).and_return(
          [event, other_event],
        )
      end

      it "includes the events in the response" do
        get "/zlb-community/c/#{category.id}/welcome.json"
        expect(response.status).to eq(200)
        expect(response.parsed_body["community"]).to eq(
          { "category_id" => category.id, "name" => "drums-lover-group" },
        )
        expect(response.parsed_body["events"]).to match(
          [include(id: event.id), include(id: other_event.id)],
        )
      end
    end

    context "with an admin user" do
      fab!(:staff_user, :admin)

      before { sign_in(staff_user) }

      it "returns 200 for admins" do
        get "/zlb-community/c/#{category.id}/welcome.json"
        expect(response.status).to eq(200)
      end

      it "returns 404 for a nonexistent category" do
        get "/zlb-community/c/999999/welcome.json"
        expect(response.status).to eq(404)
      end

      it "returns 404 for a category without a community group" do
        category_without_group = Fabricate(:category)
        get "/zlb-community/c/#{category_without_group.id}/welcome.json"
        expect(response.status).to eq(404)
      end
    end

    context "with a moderator user" do
      fab!(:staff_user, :moderator)

      it "returns 200 for moderators" do
        sign_in(staff_user)

        get "/zlb-community/c/#{category.id}/welcome.json"
        expect(response.status).to eq(200)
      end
    end

    context "with a private category" do
      fab!(:user)

      context "when permission group is the community group" do
        fab!(:category) { Fabricate(:private_category, group:) }

        it "returns 200 for user with access" do
          group.add(user)
          sign_in(user)

          get "/zlb-community/c/#{category.id}/welcome.json"
          expect(response.status).to eq(200)
          expect(response.parsed_body["community"]).to eq(
            { "category_id" => category.id, "name" => "drums-lover-group" },
          )
          expect(response.parsed_body["events"]).to eq([])
        end
      end

      context "when permission group is a different group" do
        fab!(:category) { Fabricate(:private_category, group: Fabricate(:group)) }

        it "returns 403" do
          group.add(user)
          sign_in(user)

          get "/zlb-community/c/#{category.id}/welcome.json"
          expect(response.status).to eq(403)
        end
      end
    end
  end

  describe "GET /zlb-community/c/:category_id/welcome.html" do
    fab!(:user)

    before do
      group.add(user)
      sign_in(user)
    end

    it "stores preloaded data" do
      get "/zlb-community/c/#{category.id}/welcome.html"
      expect(response.status).to eq(200)

      expect(response.body).to have_tag("div#data-preloaded") do |element|
        json = JSON.parse(element.current_scope.attribute("data-preloaded").value)
        welcome_store = JSON.parse(json["zlb-community-welcome"])
        expect(welcome_store["events"]).to eq([])
        expect(welcome_store["community"]).to eq(
          { "category_id" => category.id, "name" => "drums-lover-group" },
        )
      end
    end

    context "when the group has a full name" do
      fab!(:group) { Fabricate(:group, name: "something_else", full_name: "Drum Lovers Group") }
      it "uses the full name as community name" do
        get "/zlb-community/c/#{category.id}/welcome.html"
        expect(response.status).to eq(200)

        expect(response.body).to have_tag("div#data-preloaded") do |element|
          json = JSON.parse(element.current_scope.attribute("data-preloaded").value)
          welcome_store = JSON.parse(json["zlb-community-welcome"])
          expect(welcome_store["community"]).to eq(
            { "category_id" => category.id, "name" => "Drum Lovers Group" },
          )
        end
      end
    end
  end

  describe "GET /zlb-community/c/:category_id/event/:event_id/lobby.json" do
    fab!(:user)
    fab!(:chat_channel)
    fab!(:topic) { Fabricate(:topic, category:) }
    fab!(:post) { Fabricate(:post, topic:) }
    let!(:event) { Fabricate(:event, post:, chat_channel_id: chat_channel.id) }

    it "returns 403 for non signed-in user" do
      get "/zlb-community/c/#{category.id}/event/#{event.id}/lobby.json"
      expect(response.status).to eq(403)
    end

    context "when signed in as a non community member" do
      before { sign_in(user) }

      it "returns 403 for user not in community group" do
        get "/zlb-community/c/#{category.id}/event/#{event.id}/lobby.json"
        expect(response.status).to eq(403)
      end
    end

    context "when signed in as a community member" do
      before do
        sign_in(user)
        group.add(user)
      end

      it "returns 404 when event does not exist" do
        get "/zlb-community/c/#{category.id}/event/999999/lobby.json"
        expect(response.status).to eq(404)
      end

      it "returns 200 and chat data for community member" do
        get "/zlb-community/c/#{category.id}/event/#{event.id}/lobby.json"

        expect(response.status).to eq(200)

        body = response.parsed_body

        expect(body["community"]).to eq(
          { "category_id" => category.id, "name" => "drums-lover-group" },
        )
        expect(body["topic"]).to include(
          { "id" => event.post.topic.id, "slug" => event.post.topic.slug },
        )
        expect(body["channel"]).to be_present
        expect(body["channel"]["id"]).to eq(chat_channel.id)
      end

      context "when the event is in a subcategory" do
        fab!(:subcategory) { Fabricate(:category, parent_category: category) }
        fab!(:sub_topic) { Fabricate(:topic, category: subcategory) }
        fab!(:sub_post) { Fabricate(:post, topic: sub_topic) }
        let!(:event) { Fabricate(:event, post: sub_post, chat_channel_id: chat_channel.id) }

        it "returns 200 when event is in a subcategory" do
          get "/zlb-community/c/#{category.id}/event/#{event.id}/lobby.json"
          expect(response.status).to eq(200)
        end
      end

      context "when the event does not have a chat" do
        let!(:event) { Fabricate(:event, post:) }

        it "returns 404" do
          get "/zlb-community/c/#{category.id}/event/#{event.id}/lobby.json"
          expect(response.status).to eq(404)
        end
      end

      context "when the event belongs to a different category" do
        let!(:event) { Fabricate(:event, chat_channel_id: chat_channel.id) }

        it "returns 404" do
          get "/zlb-community/c/#{category.id}/event/#{event.id}/lobby.json"
          expect(response.status).to eq(404)
        end
      end
    end
  end

  describe "GET /c/:category_id/event/:event_id/lobby.html" do
    fab!(:user)
    fab!(:chat_channel)
    fab!(:topic) { Fabricate(:topic, category:) }
    fab!(:post) { Fabricate(:post, topic:) }
    let!(:event) { Fabricate(:event, post:, chat_channel_id: chat_channel.id) }

    before do
      group.add(user)
      sign_in(user)
    end

    it "stores preloaded chat data" do
      get "/zlb-community/c/#{category.id}/event/#{event.id}/lobby.html"

      expect(response.status).to eq(200)

      expect(response.body).to have_tag("div#data-preloaded") do |element|
        json = JSON.parse(element.current_scope.attribute("data-preloaded").value)
        chat_store = JSON.parse(json["zlb-community-lobby"])

        expect(chat_store["community"]).to eq(
          { "category_id" => category.id, "name" => "drums-lover-group" },
        )

        expect(chat_store["channel"]).to be_present
        expect(chat_store["channel"]["id"]).to eq(chat_channel.id)
      end
    end
  end
end
