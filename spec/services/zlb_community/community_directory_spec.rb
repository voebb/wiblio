# frozen_string_literal: true

RSpec.describe ZlbCommunity::CommunityDirectory do
  fab!(:member, :user)
  fab!(:moderator, :user)
  fab!(:outsider, :user)
  fab!(:admin)
  fab!(:member_group, :group)
  fab!(:moderator_group, :group)

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.enable_category_group_moderation = true
    SiteSetting.create_topic_allowed_groups = member_group.id.to_s
    member_group.add(member)
    moderator_group.add(moderator)
  end

  def create_category(permissions, parent: nil)
    Fabricate
      .build(:category, parent_category: parent, user: Discourse.system_user)
      .tap do |category|
        category.set_permissions(permissions)
        category.save!
      end
  end

  def create_community(group, permissions)
    create_category(permissions).tap do |category|
      ZlbCommunity::CategoryCommunityGroup.create!(category: category, group: group)
    end
  end

  let!(:root) do
    create_community(member_group, { member_group.id => :full, moderator_group.id => :full })
  end
  let!(:replies) do
    create_category({ member_group.id => :create_post, moderator_group.id => :full }, parent: root)
  end
  let!(:private_child) { create_category({ moderator_group.id => :full }, parent: root) }

  before { CategoryModerationGroup.create!(category: root, group: moderator_group) }

  it "paginates by visible community ID without naming intervening private communities" do
    hidden_group = Fabricate(:group)
    create_community(hidden_group, { hidden_group.id => :full })
    next_group = Fabricate(:group)
    next_group.add(member)
    next_community = create_community(next_group, { next_group.id => :full })
    guardian = Guardian.new(member)

    page = described_class.list(guardian: guardian, limit: 1)
    expect(page[:communities].pluck(:category_id)).to eq([root.id])
    expect(page[:next_after_id]).to eq(root.id)
    next_page = described_class.list(guardian: guardian, limit: 1, after_id: page[:next_after_id])
    expect(next_page[:communities].pluck(:category_id)).to eq([next_community.id])
    expect(next_page[:next_after_id]).to be_nil
  end

  it "enforces membership as well as root category visibility" do
    visible_group = Fabricate(:group)
    visible = create_community(visible_group, { Group[:everyone].id => :full })
    other_group = Fabricate(:group)
    other_group.add(outsider)
    hidden = create_community(other_group, { moderator_group.id => :full })
    guardian = Guardian.new(outsider)
    expect(described_class.list(guardian: guardian)[:communities]).to be_empty
    [visible, hidden].each do |category|
      expect {
        described_class.details(guardian: guardian, category_id: category.id)
      }.to raise_error(Discourse::NotFound)
    end
  end

  it "shows callers only their visible child categories and exact category permissions" do
    guardian = Guardian.new(member)
    details = described_class.details(guardian: guardian, category_id: root.id)
    expect(details[:dashboard_path]).to eq("/zlb-community/c/#{root.id}/dashboard")
    expect(details[:subcategories].pluck(:category_id)).to eq([replies.id])

    access = described_class.access(guardian: guardian, category_id: root.id)
    expect(access).to include(username: member.username, community_access: true)
    expect(access[:categories]).to match(
      [
        a_hash_including(
          category_id: root.id,
          can_view: true,
          can_reply: true,
          can_create_topic: true,
          can_moderate: false,
        ),
        a_hash_including(
          category_id: replies.id,
          can_view: true,
          can_reply: true,
          can_create_topic: false,
          can_moderate: false,
        ),
      ],
    )
  end

  it "enables root moderation without inheriting it in visible child categories" do
    guardian = Guardian.new(moderator)
    access = described_class.access(guardian: guardian, category_id: root.id)
    expect(access[:categories].pluck(:category_id)).to eq([root.id, replies.id, private_child.id])
    expect(access[:categories].pluck(:can_moderate)).to eq([true, false, false])

    SiteSetting.enable_category_group_moderation = false
    # Wiblio removes the derived membership. Start the new request with a
    # fresh user because User#belonging_to_group_ids is memoized on the actor.
    expect(member_group.users.exists?(moderator.id)).to eq(false)
    expect do
      described_class.details(guardian: Guardian.new(User.find(moderator.id)), category_id: root.id)
    end.to raise_error(Discourse::NotFound)
  end

  it "allows only admins to look up another account and still applies actor visibility" do
    expect do
      described_class.access(
        guardian: Guardian.new(member),
        category_id: root.id,
        username: moderator.username,
      )
    end.to raise_error(Discourse::InvalidAccess)

    access =
      described_class.access(
        guardian: Guardian.new(admin),
        category_id: root.id,
        username: member.username.upcase,
      )
    expect(access[:categories].last).to include(
      category_id: private_child.id,
      can_view: false,
      can_reply: false,
      can_create_topic: false,
      can_moderate: false,
    )

    SiteSetting.suppress_secured_categories_from_admin = true
    member_group.add(admin)
    access =
      described_class.access(
        guardian: Guardian.new(admin),
        category_id: root.id,
        username: moderator.username,
      )
    expect(access[:categories].pluck(:category_id)).to eq([root.id, replies.id])
  end

  it "stops returning communities and permission reports when Wiblio is switched off" do
    guardian = Guardian.new(admin)
    SiteSetting.zlb_community_enabled = false
    expect(described_class.list(guardian:)[:communities]).to be_empty
    expect { described_class.access(guardian:, category_id: root.id) }.to raise_error(
      Discourse::NotFound,
    )
  end

  it "matches individual Discourse posting checks for each visible category and account" do
    [member, moderator, admin, outsider].each do |user|
      subject = Guardian.new(User.find(user.id))
      report =
        described_class.access(
          guardian: Guardian.new(admin),
          category_id: root.id,
          username: user.username,
        )
      expect(report[:categories].size).to eq(3)
      report[:categories].each do |row|
        category = Category.find(row[:category_id])
        visible = subject.can_see_category?(category)
        expect(row[:can_reply]).to eq(
          visible && subject.can_create_post?(nil) && subject.can_post_in_category?(category),
        )
        expect(row[:can_create_topic]).to eq(
          visible && subject.can_create_topic_on_category?(category),
        )
      end
    end
  end

  it "loads community links in bulk when reporting category rights" do
    count =
      lambda do
        ActiveRecord::Base.uncached do
          track_sql_queries do
            report =
              described_class.access(
                guardian: Guardian.new(User.find(admin.id)),
                category_id: root.id,
              )
            expect(report[:categories].first.fetch(:can_edit)).to eq(true)
          end.length
        end
      end
    private_child.destroy!
    count.call
    one = count.call
    8.times { create_category({ member_group.id => :full }, parent: root) }
    expect(count.call).to be <= one
  end
end
