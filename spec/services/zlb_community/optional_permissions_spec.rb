# frozen_string_literal: true

require_relative "../../support/community_access_cases"

RSpec.describe ZlbCommunity::Permissions do
  include_context "with separately moderated communities"

  def rules_for(user)
    described_class.new(Guardian.new(user))
  end

  def report_for(user)
    ZlbCommunity::CommunityDirectory.access(
      guardian: Guardian.new(admin),
      category_id: root.id,
      post_id: child_post.id,
      username: user.username,
    )
  end

  it "requires a visible original in this community and an actual handout for the report" do
    expect(report_for(member).fetch(:post).fetch(:can_read_handout)).to eq(false)
    ZlbCommunity::CommunityHandout.store!(root, child_post, "Agenda.pdf", "synthetic")
    expect(report_for(member).fetch(:post)).to include(
      can_read_handout: true,
      can_modify_office_post: false,
    )
    expect(report_for(outsider).fetch(:post)).to include(
      can_read_handout: false,
      can_modify_office_post: false,
    )
    expect(rules_for(admin).allowed?("handout.read", target: child_post, root: other)).to eq(false)
    child_post.update!(hidden: true)
    expect(rules_for(member).allowed?("handout.read", target: child_post, root:)).to eq(false)
  end

  it "keeps the logo workshop separate from managing and issuing invitations",
     if: defined?(WiblioLogo::Community) do
    members.add_owner(member)
    expect(report_for(member)).to include(
      can_use_logo: true,
      can_generate_qr: false,
      can_create_qr_invitation: false,
    )
    expect(report_for(outsider)).to include(
      can_use_logo: false,
      can_generate_qr: false,
      can_create_qr_invitation: false,
    )
    mods.add(member)
    expect(report_for(member)).to include(
      can_use_logo: true,
      can_generate_qr: true,
      can_create_qr_invitation: true,
    )
    SiteSetting.max_invites_per_day = 0
    expect(report_for(member)).to include(can_generate_qr: true, can_create_qr_invitation: false)
    expect(rules_for(admin).allowed?("logo.use", target: child)).to eq(false)
    expect(rules_for(member).allowed?("logo.generate_qr", target: other)).to eq(false)
  end

  it "reports child-only Office moderation without granting community handouts",
     if: defined?(DiscourseNextcloudOffice::CloudActionPolicy) do
    SiteSetting.nextcloud_office_enabled = true
    SiteSetting.nextcloud_office_category_moderators_only = true
    SiteSetting.nextcloud_office_base_url = "https://cloud.example.invalid"
    SiteSetting.nextcloud_office_username = "office-test"
    SiteSetting.nextcloud_office_app_password = "synthetic-office-value"
    specialists.add(outsider)
    ZlbCommunity::CommunityHandout.store!(root, child_post, "Agenda.pdf", "synthetic")

    expect(
      DiscourseNextcloudOffice::CloudActionPolicy.new(outsider).can_modify_post?(child_post),
    ).to eq(true)
    expect(report_for(outsider).fetch(:post)).to include(
      can_modify_office_post: true,
      can_read_handout: false,
    )
  end

  it "reports the Office policy only on an accessible post with a configured plugin",
     if: defined?(DiscourseNextcloudOffice::CloudActionPolicy) do
    SiteSetting.nextcloud_office_enabled = true
    SiteSetting.nextcloud_office_category_moderators_only = true
    specialists.add(member)
    expect(report_for(member).dig(:post, :can_modify_office_post)).to eq(false)
    SiteSetting.nextcloud_office_base_url = "https://cloud.example.invalid"
    SiteSetting.nextcloud_office_username = "office-test"
    SiteSetting.nextcloud_office_app_password = "synthetic-office-value"
    expect(report_for(member).dig(:post, :can_modify_office_post)).to eq(true)
    expect(rules_for(admin).allowed?("office.modify_post", target: child_post, root: other)).to eq(
      false,
    )
    specialists.remove(member)
    expect(report_for(member).dig(:post, :can_modify_office_post)).to eq(false)
    SiteSetting.nextcloud_office_enabled = false
    expect(report_for(admin).dig(:post, :can_modify_office_post)).to eq(false)
  end
end
