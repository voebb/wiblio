# frozen_string_literal: true

require_relative "../support/event_helpers"
require_relative "../support/preload_helpers"

RSpec.describe "Permanent community lobby" do
  include ZlbCommunity::EventHelpers
  include ZlbCommunity::PreloadHelpers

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
    enable_events_plugin(true)
    SiteSetting.discourse_post_event_enabled = true
    category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = group.id
    category.set_permissions(group.id => :full)
    category.save!
    ZlbCommunity::SyncCommunityGroup.on_category_changed(category)
    category.reload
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

  it "rejects a copied permanent lobby on the direct JSON and HTML routes" do
    configure_lobby("other.example.invalid")
    sign_in(user)
    get lobby
    expect(response.status).to eq(404)
    get lobby.sub(".json", ".html")
    expect(response.status).to eq(404)
  end

  it "agrees on the lobby without exposing its identifiers in access reports" do
    actor = Guardian.new(user)
    rights = ZlbCommunity::Permissions.new(actor)
    expect(rights.allowed?("lobby.join", target: category)).to eq(true)
    expect(rights.lobby_event_id(category)).to eq(event.id)
    report =
      ZlbCommunity::CommunityDirectory.access(
        guardian: Guardian.new(admin),
        category_id: category.id,
        username: user.username,
      )
    expect(report[:can_join_lobby]).to eq(true)
    expect(report.keys).not_to include(:event_id, :lobby_event_id, :channel_id)
    channel.update!(status: :closed)
    expect(rights.allowed?("lobby.join", target: category)).to eq(false)
    expect(rights.lobby_event_id(category)).to be_nil
  end

  it "requires membership even for a category moderator who can view the dashboard" do
    SiteSetting.enable_category_group_moderation = true
    mods = Fabricate(:group)
    local_mod = Fabricate(:active_user)
    category.set_permissions(group.id => :full, mods.id => :full)
    category.save!
    CategoryModerationGroup.create!(group: mods, category: category)
    mods.add(local_mod)
    # Simulate moderation before ownership reconciliation adds the membership.
    group.group_users.where(user: local_mod).delete_all
    expect(group.users).not_to include(local_mod)
    sign_in(local_mod)
    get dashboard
    expect(response.status).to eq(200)
    expect(response.parsed_body.dig("community", "lobby_event_id")).to be_nil
    get lobby
    expect(response.status).to eq(404)
  end

  it "denies a permanent event that became public, even for an admin" do
    event.update!(status: ZlbCommunity.events_namespace::Event.statuses[:public])
    sign_in(admin)
    get dashboard
    expect(response.parsed_body.dig("community", "lobby_event_id")).to be_nil
    get lobby
    expect(response.status).to eq(404)
  end

  it "does not accept an alias route through a separately linked child community" do
    child = Fabricate.build(:category, parent_category: category, user: Discourse.system_user)
    child.set_permissions(group.id => :full)
    child.save!
    topic.update!(category: child)
    channel.update!(chatable: child)
    sign_in(admin)
    get lobby
    expect(response.status).to eq(200)

    child_group = Fabricate(:group)
    child.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = child_group.id
    child.save!
    ZlbCommunity::SyncCommunityGroup.on_category_changed(child)
    get "/zlb-community/c/#{child.id}/event/#{event.id}/lobby.json"
    expect(response.status).to eq(404)
    get lobby
    expect(response.status).to eq(404)
    get dashboard
    expect(response.parsed_body.dig("community", "lobby_event_id")).to be_nil
  end

  it "keeps the original registration when the event topic moves to another community" do
    other = Fabricate(:category_with_definition)
    other_group = Fabricate(:group)
    other.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = other_group.id
    other.set_permissions(other_group.id => :full)
    other.save!
    ZlbCommunity::SyncCommunityGroup.on_category_changed(other)
    other_group.add(user)
    topic.update!(category: other)
    sign_in(user)
    get "/zlb-community/c/#{other.id}/event/#{event.id}/lobby.json"
    expect(response.status).to eq(404)
    get lobby
    expect(response.status).to eq(404)
  end

  it "withdraws the permanent lobby if the calendar is disabled but post events stay on" do
    enable_events_plugin(false)
    expect(SiteSetting.discourse_post_event_enabled).to eq(true)
    sign_in(user)
    get dashboard
    expect(response.status).to eq(200)
    expect(response.parsed_body.dig("community", "lobby_event_id")).to be_nil
    report =
      ZlbCommunity::CommunityDirectory.access(
        guardian: Guardian.new(user),
        category_id: category.id,
      )
    expect(report[:can_join_lobby]).to eq(false)
    get lobby
    expect(response.status).to eq(404)
  end

  it "only offers authorized permanent lobbies on the welcome page alongside ordinary chats" do
    ordinary =
      Fabricate(
        :event,
        post: Fabricate(:post, topic:),
        chat_enabled: true,
        chat_channel_id: channel.id,
      )
    [event, ordinary].each do |item|
      Fabricate(:event_date, event: item, starts_at: 20.minutes.from_now, ends_at: 2.hours.from_now)
    end
    sign_in(user)
    path = "/zlb-community/c/#{category.id}/welcome"
    get "#{path}.json"
    expect(response.parsed_body.fetch("events").pluck("chat_enabled")).to eq([true, true])
    configure_lobby("other.example.invalid")
    get "#{path}.json"
    items = response.parsed_body.fetch("events").index_by { |item| item.fetch("id") }
    expect(items.fetch(event.id).fetch("chat_enabled")).to eq(false)
    expect(items.fetch(ordinary.id).fetch("chat_enabled")).to eq(true)
    get "#{path}.html"
    html = JSON.parse(preloaded_json.fetch("zlb-community-welcome"))
    expect(html.fetch("events")).to match_array(items.values)
  end

  it "offers one link per visible current chat alongside the permanent lobby" do
    first = Fabricate(:chat_channel, chatable: category, name: "Writing")
    second = Fabricate(:chat_channel, chatable: category, name: "Reading")
    chats =
      [channel, first, first, second].map do |chat|
        item =
          Fabricate(
            :event,
            post: Fabricate(:post, topic:),
            chat_enabled: true,
            chat_channel_id: chat.id,
          )
        Fabricate(:event_date, event: item, starts_at: 20.minutes.ago, ends_at: 1.hour.from_now)
        item
      end
    sign_in(user)
    get dashboard
    community = response.parsed_body.fetch("community")
    expect(community["lobby_event_id"]).to eq(event.id)
    expect(community["event_lobbies"]).to contain_exactly(
      { "event_id" => chats[1].id, "name" => first.name },
      { "event_id" => chats[3].id, "name" => second.name },
    )

    first.update!(status: :closed)
    chats.last.post.update!(hidden: true)
    configure_lobby("other.example.invalid")
    Fabricate(:event_date, event:, starts_at: 20.minutes.ago, ends_at: 1.hour.from_now)
    get dashboard
    expect(response.parsed_body.dig("community", "event_lobbies")).to eq(
      [{ "event_id" => chats.first.id, "name" => channel.name.presence || topic.title }],
    )
  end

  it "keeps a second event in the same category on its regular chat route" do
    ordinary = Fabricate(:event, post: Fabricate(:post, topic:), chat_channel_id: channel.id)
    sign_in(user)
    get "/zlb-community/c/#{category.id}/event/#{ordinary.id}/lobby.json"
    expect(response.status).to eq(200)
    expect(response.parsed_body.dig("channel", "id")).to eq(channel.id)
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
