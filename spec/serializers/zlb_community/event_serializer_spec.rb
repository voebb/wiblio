# frozen_string_literal: true

RSpec.describe ZlbCommunity::EventSerializer do
  fab!(:category)
  fab!(:topic) { Fabricate(:topic, category:) }
  fab!(:post) { Fabricate(:post, topic:) }
  let(:scope) { Guardian.new }

  it "includes the associated post and topic and chat channel URL" do
    event = Fabricate(:event, post:)
    json = described_class.new(event, scope:, root: false).as_json
    expect(json[:post]).to include(id: post.id, topic: include(id: topic.id, title: topic.title))
  end

  it "includes the event name and chat channel URL" do
    event = Fabricate(:event, post:, name: "Test event")
    json = described_class.new(event, scope:, root: false).as_json
    expect(json).to include(name: event.name, lobby_url: nil)
  end

  it "falls back to the topic title when the event has no name" do
    event = Fabricate(:event, post:)
    json = described_class.new(event, scope: Guardian.new, root: false).as_json
    expect(json[:name]).to eq(topic.title)
  end

  context "when the event has a chat channel" do
    fab!(:chat_channel)

    it "returns the chat channel url" do
      event = Fabricate(:event, post:, chat_channel:)
      json = described_class.new(event, scope:, root: false).as_json
      expect(json[:lobby_url]).to eq("/zlb-community/c/#{category.id}/event/#{event.id}/lobby")
    end
  end
end
