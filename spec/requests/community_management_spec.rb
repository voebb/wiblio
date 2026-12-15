# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe ZlbCommunity::ManagementController do
  fab!(:admin)
  fab!(:manager, :user)
  fab!(:member, :user)
  fab!(:candidate, :user)
  fab!(:members, :group)
  fab!(:mods, :group)
  fab!(:root, :category_with_definition)
  fab!(:other, :category)
  let(:path) { "/zlb-community/c/#{root.id}/management" }

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.enable_category_group_moderation = true
    root.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = members.id
    root.set_permissions(members.id => :full, mods.id => :full)
    root.save!
    ZlbCommunity::SyncCommunityGroup.on_category_changed(root)
    CategoryModerationGroup.create!(group: mods, category: root)
    mods.add(manager)
    members.add(member)
    sign_in(manager)
  end

  def category(**params)
    post "#{path}/category.json",
         params: { name: "Leseraum", icon: "book-open", color: "606abc" }.merge(params),
         as: :json
  end

  def membership(operation, user = member)
    post "#{path}/membership.json",
         params: {
           operation: operation,
           username: user.username,
           reason: "Test",
         },
         as: :json
  end

  it "keeps ordinary members out of management" do
    sign_in(member)
    get "#{path}.json"
    expect(response.status).to eq(403)
    category(target_id: root.id)
    expect(response.status).to eq(403)
    membership("invite", candidate)
    expect(response.status).to eq(403)
  end

  it "rejects a stale save after the management dialog has opened" do
    members.add(manager)
    get "#{path}.json"
    expect(response.status).to eq(200)
    original = root.name
    mods.remove(manager)
    category(target_id: root.id)
    expect(response.status).to eq(403)
    expect(root.reload.name).to eq(original)
  end

  it "does not reuse a read guardian after moderation is withdrawn within the same request" do
    members.add(manager)
    service = ZlbCommunity::CommunityManagement.new(Guardian.new(manager), root.reload)
    original = root.name
    mods.remove(manager)
    params = ActionController::Parameters.new(target_id: root.id, name: "Revoked", color: "606abc")
    expect { service.save_category!(params) }.to raise_error(Discourse::InvalidAccess)
    expect(root.reload.name).to eq(original)
  end

  it "does not add per-child permission queries to the management list" do
    children = []
    add_child =
      lambda do
        item = Fabricate.build(:category, parent_category: root, user: Discourse.system_user)
        item.set_permissions(mods.id => :full, members.id => :full)
        item.save!
        CategoryModerationGroup.create!(group: mods, category: item)
        children << item
      end
    query_count =
      lambda do
        ActiveRecord::Base.uncached do
          track_sql_queries do
            service =
              ZlbCommunity::CommunityManagement.new(
                Guardian.new(User.find(manager.id)),
                Category.find(root.id),
              )
            expect(service.settings.fetch(:categories).pluck(:id)).to match_array(
              [root.id, *children.map(&:id)],
            )
          end.length
        end
      end
    add_child.call
    query_count.call
    one = query_count.call
    8.times { add_child.call }
    nine = query_count.call
    expect(nine).to be <= one
  end

  it "updates presentation only and retains the community's identity and ACL" do
    get "#{path}.json"
    expect(response.status).to eq(200)
    category(target_id: root.id, permissions: { everyone: 1 }, parent_category_id: other.id)
    expect(response.status).to eq(200)
    expect(root.reload).to have_attributes(
      name: "Leseraum",
      icon: "book-open",
      style_type: "icon",
      color: "606ABC",
      parent_category_id: nil,
      community_group: members,
    )
    expect(root.category_groups.pluck(:group_id)).to contain_exactly(mods.id, members.id)
    expect(Guardian.new(manager).can_edit_category?(other)).to be_falsey
  end

  it "rejects other roots, invalid icons and children moderated by other people" do
    category(target_id: other.id)
    expect(response.status).to eq(403)
    category(target_id: root.id, icon: "<svg>")
    expect(response.status).to eq(400)
    child =
      Category.new(name: "Anderer Bereich", parent_category: root, user: Discourse.system_user)
    child.set_permissions(mods.id => :full)
    child.save!
    category(target_id: child.id)
    expect(response.status).to eq(403)
  end

  it "uses the Discourse icon catalogue and round-trips emojis and plain squares" do
    category(target_id: root.id, style_type: "icon", icon: "magnifying-glass")
    expect(response.status).to eq(200)
    expect(root.reload.icon).to eq("magnifying-glass")
    category(target_id: root.id, style_type: "emoji", emoji: "books")
    expect(response.status).to eq(200)
    expect(root.reload).to have_attributes(style_type: "emoji", emoji: "books", icon: nil)
    get "#{path}.json"
    expect(response.parsed_body.fetch("categories").first).to include(
      "emoji" => "books",
      "style_type" => "emoji",
    )
    category(target_id: root.id, style_type: "square")
    expect(response.status).to eq(200)
    expect(root.reload).to have_attributes(style_type: "square", emoji: nil, icon: nil)
  end

  it "rejects unknown styles, unsupported icons and invalid or disabled emojis" do
    category(target_id: root.id, style_type: "unknown")
    expect(response.status).to eq(400)
    category(target_id: root.id, style_type: "icon", icon: "not-an-installed-wiblio-icon")
    expect(response.status).to eq(400)
    category(target_id: root.id, style_type: "emoji", emoji: "not-an-emoji")
    expect(response.status).to eq(400)
    SiteSetting.enable_emoji = false
    category(target_id: root.id, style_type: "emoji", emoji: "books")
    expect(response.status).to eq(400)
  end

  it "counts all direct children, accepts the ninth and still allows edits at capacity" do
    8.times do |index|
      child =
        Category.new(name: "Section #{index}", parent_category: root, user: Discourse.system_user)
      child.set_permissions(members.id => :full)
      child.save!
    end
    get "#{path}.json"
    expect(response.parsed_body).to include("subcategory_count" => 8, "subcategory_limit" => 9)
    expect(response.parsed_body.fetch("categories").pluck("id")).to eq([root.id])

    category(visibility: "moderators")
    expect(response.status).to eq(200)
    ninth_id = response.parsed_body.fetch("id")

    get "#{path}.json"
    expect(response.parsed_body).to include("subcategory_count" => 9, "subcategory_limit" => 9)
    expect { category(name: "Overflow", visibility: "members") }.not_to change(Category, :count)
    expect(response.status).to eq(422)
    expect(response.parsed_body.fetch("errors")).to include(
      I18n.t("activerecord.errors.models.category.community_subcategory_limit", limit: 9),
    )

    category(target_id: ninth_id, name: "Renamed")
    expect(response.status).to eq(200)
    expect(Category.find(ninth_id).name).to eq("Renamed")
    expect(root.subcategories.count).to eq(9)
  end

  it "creates a private child with just the moderation group from the start" do
    category(visibility: "moderators", group_id: members.id, parent_category_id: other.id)
    expect(response.status).to eq(200)
    child = Category.find(response.parsed_body["id"])
    expect(child.parent_category).to eq(root)
    expect(child.moderating_group_ids).to eq([mods.id])
    expect(child.category_groups.pluck(:group_id)).to eq([mods.id])
    expect(Guardian.new(member).can_see_category?(child)).to be_falsey
    expect(Guardian.new(manager).can_see_category?(child)).to be_truthy
    category(target_id: child.id, name: "Team", visibility: "members")
    expect(response.status).to eq(200)
    expect(child.reload.category_groups.pluck(:group_id)).to eq([mods.id])
  end

  it "creates a child visible to members and moderators but not strangers" do
    category(visibility: "members")
    expect(response.status).to eq(200)
    child = Category.find(response.parsed_body["id"])
    expect(child.category_groups.pluck(:group_id)).to contain_exactly(mods.id, members.id)
    expect(Guardian.new(candidate).can_see_category?(child)).to be_falsey
  end

  it "serves the cover only to people with dashboard access" do
    require "vips"
    image = Base64.strict_encode64(Vips::Image.black(64, 32).jpegsave_buffer)
    post "#{path}/cover.json", params: { cover_secret: image }, as: :json
    expect(response.status).to eq(200)
    sign_in(member)
    get "/zlb-community/c/#{root.id}/cover.jpg"
    expect(response.media_type).to eq("image/jpeg")
    expect(response.headers["Cache-Control"]).to include("no-store")
    sign_in(candidate)
    get "/zlb-community/c/#{root.id}/cover.jpg"
    expect(response.status).to be_in([403, 404])
  end

  it "only offers member operations that the server permits in this management dialog" do
    get "#{path}.json"
    expect(response.parsed_body.fetch("member_operations")).to eq(%w[invite remove ban unblock])
    sign_in(admin)
    get "#{path}.json"
    expect(response.parsed_body.fetch("member_operations")).to eq(
      %w[invite remove ban unblock block_all unblock_all],
    )
    CategoryModerationGroup.create!(group: members, category: other)
    get "#{path}.json"
    expect(response.parsed_body.fetch("member_operations")).to eq(%w[unblock block_all unblock_all])
  end

  it "does not turn direct group changes into web form operations" do
    membership("add_direct", candidate)
    expect(response.status).to eq(400)
    expect(members.users.exists?(candidate.id)).to eq(false)
    membership("remove_direct")
    expect(response.status).to eq(400)
    expect(members.users.exists?(member.id)).to eq(true)
  end

  it "requires a personal invitation and admits only the invited account" do
    membership("invite", candidate)
    expect(response.status).to eq(200)
    expect(members.users).not_to include(candidate)
    expect(ZlbCommunity::CommunityMembership.inbox(candidate)[:invitations].first[:id]).to eq(
      root.id,
    )
    sign_in(candidate)
    post "/zlb-community/invitations/#{root.id}.json", params: { answer: "accept" }, as: :json
    expect(response.status).to eq(200)
    expect(members.users.reload).to include(candidate)
    expect(candidate.reload.default_community_category).to eq(root)
  end

  it "rejects an old invitation after the issuing moderator loses permission" do
    membership("invite", candidate)
    expect(response.status).to eq(200)
    mods.remove(manager)
    sign_in(candidate)
    post "/zlb-community/invitations/#{root.id}.json", params: { answer: "accept" }, as: :json
    expect(response.status).to eq(403)
    expect(members.users).not_to include(candidate)
  end

  it "does not let moderators remove group owners or grant membership to a privileged group" do
    members.add_owner(member)
    membership("ban")
    expect(response.status).to eq(403)
    expect(members.users).to include(member)
    CategoryModerationGroup.create!(group: members, category: other)
    membership("invite", candidate)
    expect(response.status).to eq(403)
  end

  it "keeps local block reasons private to the community and central admins" do
    membership("ban")
    get "#{path}.json"
    expect(response.parsed_body.fetch("blocks").first.fetch("username")).to eq(member.username)
    sign_in(admin)
    membership("block_all")
    get "#{path}.json"
    expect(response.parsed_body.fetch("blocks").pluck("scope")).to contain_exactly("all", root.id)
    sign_in(manager)
    get "#{path}.json"
    expect(response.parsed_body.fetch("blocks").pluck("scope")).to eq([root.id])
  end

  it "lets members rejoin after an ordinary removal and provides a fallback" do
    membership("remove")
    expect(response.status).to eq(200)
    expect(ZlbCommunity::CommunityMembership.inbox(member.reload)[:removed]).to be_truthy
    members.add(member)
    expect(member.reload.default_community_category).to eq(root)
  end

  it "prevents re-entry via bulk, direct and moderator group membership while leaving other groups intact" do
    another = Fabricate(:group)
    ZlbCommunity::CategoryCommunityGroup.create!(category: other, group: another)
    another.add(member)
    membership("ban")
    expect(response.status).to eq(200)
    expect(admin.notifications.where(notification_type: Notification.types[:custom])).to exist
    expect(member.reload.default_community_category).to eq(other)
    expect { members.add(member) }.to raise_error(Discourse::InvalidAccess)
    expect { members.add_owner(member) }.to raise_error(Discourse::InvalidAccess)
    expect { mods.add(member) }.to raise_error(Discourse::InvalidAccess)
    expect(another.users).to include(member)
    membership("unblock")
    expect(response.status).to eq(200)
    members.add(member)
    expect(members.users).to include(member)
  end

  it "reserves future cross-community blocks to admins without removing existing memberships" do
    membership("block_all")
    expect(response.status).to eq(403)
    sign_in(admin)
    membership("block_all")
    expect(response.status).to eq(200)
    another = Fabricate(:group)
    ZlbCommunity::CategoryCommunityGroup.create!(category: other, group: another)
    expect { another.add(member) }.to raise_error(Discourse::InvalidAccess)
    expect(members.users).to include(member)
    unrelated = Fabricate(:group)
    unrelated.add(member)
    expect(unrelated.users).to include(member)
    membership("unblock_all")
    another.add(member)
    expect(another.users).to include(member)
  end

  context "with a member's post" do
    fab!(:topic) { Fabricate(:topic, category: root, user: member) }
    fab!(:message) { Fabricate(:post, user: member, topic: topic) }

    def moderate(operation, **params)
      post "/zlb-community/posts/#{message.id}/moderation.json",
           params: { topic_id: topic.id, operation: operation, author_id: member.id }.merge(params),
           as: :json
    end

    it "shows a scoped action history even without any reviewable items" do
      moderate("lock")
      path = "/zlb-community/posts/#{message.id}/moderation.json?topic_id=#{topic.id}"
      get path
      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("reviews")).to be(false)
      event = response.parsed_body.fetch("events").sole
      expect(event.keys).to contain_exactly("actor", "operation", "at")
      expect(event.fetch("operation")).to eq("lock")
      expect(event.fetch("actor")).to eq(manager.username)
      sign_in(member)
      get path
      expect(response.status).to eq(403)
    end

    it "links pending reviews only on the correct topic and preserves review decisions" do
      Fabricate(:reviewable_flagged_post, category: root, topic: topic, target: message)
      message.update_column(:hidden, true)
      get "/zlb-community/posts/#{message.id}/moderation.json?topic_id=#{topic.id}"
      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("pending")).to be(true)
      expect(response.parsed_body.fetch("can_unhide")).to be(false)
      moderate("unhide")
      expect(response.status).to eq(403)
    end

    it "changes the author of a single post to another community member with a log entry" do
      moderate("owner", username: candidate.username)
      expect(response.status).to eq(403)
      members.add(candidate)
      moderate("owner", username: candidate.username)
      expect(response.status).to eq(200)
      expect(message.reload.user).to eq(candidate)
      expect(UserHistory.exists?(post_id: message.id, custom_type: "wiblio_owner")).to be(true)
      expect(Guardian.new(manager).can_change_post_owner?).to be_falsey
    end

    it "locks posts, changes topic time and permits local translation without global rights" do
      SiteSetting.content_localization_enabled = true
      expect(Guardian.new(manager).can_localize_post?(message)).to be_truthy
      expect(Guardian.new(manager).can_wiki?(message)).to be_truthy
      moderate("lock")
      expect(response.status).to eq(200)
      expect(message.reload.locked?).to be_truthy
      moderate("unlock")
      expect(response.status).to eq(200)
      time = 3.days.ago.to_i
      moderate("timestamp", timestamp: time)
      expect(response.status).to eq(200)
      expect(topic.reload.created_at.to_i).to eq(time)
      moderate("timer", timestamp: 2.days.from_now.to_i)
      expect(response.status).to eq(200)
      expect(
        TopicTimer.exists?(timerable_id: topic.id, status_type: TopicTimer.types[:close]),
      ).to be(true)
    end

    it "rejects staff attribution, missing membership, invalid times and a non-moderator" do
      moderate("owner", username: admin.username)
      expect(response.status).to eq(403)
      moderate("timestamp", timestamp: 1.day.from_now.to_i)
      expect(response.status).to eq(400)
      sign_in(member)
      moderate("lock")
      expect(response.status).to eq(403)
      expect(message.reload.locked?).to be_falsey
    end

    it "never delegates private messages or an ordinary category outside Wiblio" do
      guardian = Guardian.new(manager)
      private_post = Fabricate(:post, topic: Fabricate(:private_message_topic, user: manager))
      expect(guardian.wiblio_post_root(private_post)).to be_nil
      CategoryModerationGroup.create!(group: mods, category: other)
      ordinary = Fabricate(:post, topic: Fabricate(:topic, category: other))
      expect(Guardian.new(manager).wiblio_post_root(ordinary)).to be_nil
    end

    it "checks the actual topic and current category on every operation" do
      moderate("lock", topic_id: Fabricate(:topic).id)
      expect(response.status).to eq(403)
      topic.update_column(:category_id, other.id)
      moderate("lock")
      expect(response.status).to eq(403)
      expect(Guardian.new(manager).wiblio_post_root(message.reload)).to be_nil
    end
  end
end

RSpec.describe "Community management across roles" do
  include_context "with separately moderated communities"

  it "keeps anonymous visitors and non-members out of the private dashboard" do
    get "#{url}/dashboard.json"
    expect(response.status).to eq(403)
    sign_in(outsider)
    get "#{url}/dashboard.json"
    expect(response.status).to eq(403)
  end

  it "lets a group owner manage their group without granting category management" do
    members.add_owner(member)
    expect(Guardian.new(member.reload).can_edit_group?(members)).to eq(true)
    sign_in(member)
    get "#{url}/dashboard.json"
    expect(response.parsed_body.fetch("community").fetch("can_manage")).to eq(false)
    get "#{url}/management.json"
    expect(response.status).to eq(403)
  end

  it "allows local post moderation without promoting the child moderator to either root" do
    specialists.add(member)
    other_members.add(member)
    sign_in(member)
    get "/zlb-community/posts/#{child_post.id}/moderation.json",
        params: {
          topic_id: child_post.topic_id,
        }
    expect(response.status).to eq(200)
    [root, other].each do |community|
      get "/zlb-community/c/#{community.id}/management.json"
      expect(response.status).to eq(403)
    end
  end
end
