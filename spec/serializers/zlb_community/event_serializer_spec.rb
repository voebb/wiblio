# frozen_string_literal: true

RSpec.describe ZlbCommunity::EventSerializer do
  fab!(:category)
  fab!(:topic) { Fabricate(:topic, category:) }
  fab!(:post) { Fabricate(:post, topic:) }
  let(:scope) { Guardian.new }

  it "includes the associated post and topic" do
    event = Fabricate(:event, post:)
    json = described_class.new(event, scope:, root: false).as_json
    expect(json[:post]).to include(id: post.id, topic: include(id: topic.id, title: topic.title))
  end

  it "includes the event id, name, category_id and whether chat is enabled" do
    event = Fabricate(:event, post:, name: "Test event")
    json = described_class.new(event, scope:, root: false).as_json
    expect(json).to include(
      name: event.name,
      id: event.id,
      category_id: category.id,
      chat_enabled: false,
    )
  end

  it "falls back to the topic title when the event has no name" do
    event = Fabricate(:event, post:)
    json = described_class.new(event, scope:, root: false).as_json
    expect(json[:name]).to eq(topic.title)
  end

  it "has chat_enabled set to true when the event has a chat" do
    event = Fabricate(:event, post:, chat_enabled: true)
    json = described_class.new(event, scope:, root: false).as_json
    expect(json[:chat_enabled]).to eq(true)
  end
end
