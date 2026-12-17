# frozen_string_literal: true

require_relative "../../support/community_access_cases"

RSpec.describe ZlbCommunity::Permissions, "#member_operations" do
  include_context "with separately moderated communities"

  def rights(user, category = root)
    described_class.new(Guardian.new(user)).member_operations(category)
  end

  it "distinguishes existing group ownership from Wiblio management" do
    members.add_owner(member)
    expect(rights(member)).to contain_exactly("add_direct", "remove_direct")
    expect(rights(member, other)).to be_empty
    expect(rights(outsider)).to be_empty
    expect(rights(nil)).to be_empty
  end

  it "does not grant member operations to an ordinary member or a child moderator" do
    expect(rights(member)).to be_empty
    specialists.add(member)
    expect(rights(member.reload)).to be_empty
    expect(rights(member, child)).to be_empty
  end

  it "restricts global blocks to admins and removes derived access with the assignment" do
    mods.add(member)
    expect(rights(member)).to match_array(%w[invite remove ban unblock add_direct remove_direct])
    expect(rights(admin)).to match_array(
      %w[invite remove ban unblock block_all unblock_all add_direct remove_direct],
    )
    mods.remove(member)
    expect(rights(User.find(member.id))).to be_empty
  end

  it "retains independent ownership after category moderation ends" do
    members.add_owner(member)
    mods.add(member)
    mods.remove(member)
    expect(rights(User.find(member.id))).to contain_exactly("add_direct", "remove_direct")
  end

  it "prevents member changes through moderator groups and still allows lifting a local block" do
    mods.add(member)
    CategoryModerationGroup.create!(group: members, category: other)
    expect(rights(User.find(member.id))).to eq(["unblock"])
    expect(rights(admin)).to match_array(%w[unblock block_all unblock_all])
  end

  it "stops offering actions when Wiblio is switched off" do
    SiteSetting.zlb_community_enabled = false
    expect(rights(admin)).to be_empty
  end

  it "does not let a cached management authorization survive loss of the role" do
    mods.add(member)
    service = ZlbCommunity::CommunityMembership.new(Guardian.new(member), root)
    mods.remove(member)
    params = ActionController::Parameters.new(operation: "invite", username: outsider.username)
    expect { service.change!(params) }.to raise_error(Discourse::InvalidAccess)
    expect(ZlbCommunity::CommunityMembership.inbox(outsider)[:invitations]).to be_empty
  end

  it "checks group eligibility once for the operations in one report and reads it again next time" do
    permissions = described_class.new(Guardian.new(admin))
    queries =
      ActiveRecord::Base.uncached do
        track_sql_queries do
          expect(permissions.member_operations(root)).to include("invite", "remove", "ban")
        end
      end
    expect(queries.grep(/FROM "category_groups"/i).length).to eq(1)
    members.update!(grant_trust_level: 2)
    expect(permissions.member_operations(root.reload)).not_to include("invite", "remove", "ban")
  end

  it "does not reuse cached group ownership for a direct change" do
    members.add_owner(member)
    actor = Guardian.new(member)
    User.cache do
      expect(actor.can_edit?(members)).to eq(true)
      # A commit on another connection does not invalidate this request's cache.
      User.uncached(dirties: false) do
        members.group_users.find_by!(user: member).update_columns(owner: false)
      end
      expect do
        ZlbCommunity::ChangeCommunityMembership.new(actor).call(
          category_id: root.id,
          username: outsider.username,
          member: true,
        )
      end.to raise_error(Discourse::InvalidAccess)
    end
    expect(members.users.exists?(outsider.id)).to eq(false)
  end

  it "offers no writes for suspended or inactive accounts" do
    mods.add(member)
    member.update_columns(suspended_till: 1.day.from_now)
    expect(rights(member.reload)).to be_empty
    member.update_columns(suspended_till: nil, active: false)
    expect(rights(member.reload)).to be_empty
  end

  it "locks the community link before the user, like moderator ownership reconciliation" do
    check_order =
      lambda do |&write|
        queries = track_sql_queries(&write).grep(/FOR UPDATE/i)
        tables = queries.filter_map { |query| query[/FROM "([^"]+)"/i, 1] }
        expect(tables & [ZlbCommunity::CategoryCommunityGroup.table_name, "users"]).to eq(
          [ZlbCommunity::CategoryCommunityGroup.table_name, "users"],
        )
      end
    guardian = Guardian.new(admin)
    service = ZlbCommunity::CommunityMembership.new(guardian, root)
    check_order.call do
      service.change!(
        ActionController::Parameters.new(operation: "invite", username: outsider.username),
      )
    end
    check_order.call { ZlbCommunity::CommunityMembership.respond!(outsider, root.id, "accept") }
    check_order.call do
      ZlbCommunity::ChangeCommunityMembership.new(guardian).call(
        category_id: root.id,
        username: outsider.username,
        member: false,
      )
    end
  end
end
