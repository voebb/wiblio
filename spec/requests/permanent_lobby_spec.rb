# frozen_string_literal: true

RSpec.describe "Permanent community lobby" do
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:admin)
  fab!(:group)
  fab!(:category, :category_with_definition)
  fab!(:topic) { Fabricate(:topic, category:) }
  fab!(:post) { Fabricate(:post, topic:) }
  fab!(:channel) { Fabricate(:chat_channel, chatable: category) }
  fab!(:event) do
    Fabricate(
      :event,
      post:,
      chat_enabled: true,
      chat_channel_id: channel.id,
      status: ZlbCommunity.events_namespace::Event.statuses[:private],
    )
  end

  let(:dashboard) { "/zlb-community/c/#{category.id}/dashboard.json" }
  let(:lobby) { "/zlb-community/c/#{category.id}/event/#{event.id}/lobby.json" }

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.chat_enabled = true
    SiteSetting.discourse_post_event_enabled = true
    category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = group.id
    category.set_permissions(group.id => :full)
    category.save!
    ZlbCommunity::SyncCommunityGroup.on_category_changed(category)
    group.add(user)
    configure_lobby(Discourse.current_hostname)
  end

  def configure_lobby(host)
    PluginStore.set(
      ZlbCommunity::PermanentLobby::STORE,
      category.id.to_s,
      { "host" => host, "event_id" => event.id },
    )
  end

  it "offers a stable chat route to a member independent of the next occurrence" do
    sign_in(user)
    get dashboard
    expect(response.parsed_body.dig("community", "lobby_event_id")).to eq(event.id)
    get lobby
    expect(response.parsed_body.dig("channel", "id")).to eq(channel.id)
  end

  it "lets an administrator join without adding an extra membership" do
    sign_in(admin)
    get dashboard
    expect(response.parsed_body.dig("community", "lobby_event_id")).to eq(event.id)
    get lobby
    expect(response.status).to eq(200)
  end

  it "does not advertise a lobby belonging to another host" do
    configure_lobby("other.example.invalid")
    sign_in(user)
    get dashboard
    expect(response.status).to eq(200)
    expect(response.parsed_body.dig("community", "lobby_event_id")).to be_nil
  end

  it "blocks both the dashboard and direct access by nonmembers" do
    sign_in(Fabricate(:user))
    get dashboard
    expect(response.status).to eq(403)
    get lobby
    expect(response.status).to eq(403)
  end

  it "withdraws the link and direct access when the channel closes" do
    channel.update!(status: :closed)
    sign_in(user)
    get dashboard
    expect(response.parsed_body.dig("community", "lobby_event_id")).to be_nil
    get lobby
    expect(response.status).to eq(404)
  end
end
