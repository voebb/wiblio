# frozen_string_literal: true

RSpec.describe "Provisioning a Wiblio community" do
  fab!(:managers, :group)
  fab!(:manager, :user)
  fab!(:reader, :user)
  fab!(:moderator, :user)

  let(:path) { "/zlb-community/new-community" }

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.enable_category_group_moderation = true
  end

  it "provides the community form to an administrator" do
    sign_in(Fabricate(:admin))
    get path
    expect(response.status).to eq(200)
  end

  it "refuses to create communities for a regular user" do
    sign_in(reader)
    expect { post "#{path}.json", params: { name: "Lesekreis" } }.not_to change(Category, :count)
    expect(response.status).to eq(403)
  end

  context "with a delegated community manager" do
    before do
      SiteSetting.zlb_community_creation_allowed_groups = managers.id.to_s
      managers.add(manager)
      sign_in(manager)
    end

    it "creates a complete community with scoped moderation and starter content" do
      RateLimiter.enable
      post "#{path}.json", params: { name: "Lesekreis Ägäis" }
      expect(response.status).to eq(201)
      root = Category.find(response.parsed_body.fetch("category_id"))
      expect(root.name).to eq("Lesekreis Ägäis")
      expect(root.parent_category_id).to be_nil
      expect(root.topic).to be_present

      member_group = root.community_group
      moderation_group = root.moderating_groups.sole
      expect(root.groups.pluck(:id)).to contain_exactly(member_group.id, moderation_group.id)
      expect(member_group.users).to include(manager)
      expect(moderation_group.users).to include(manager)
      children = Category.where(parent_category_id: root.id)
      expect(children.size).to eq(4)
      expect(
        CategoryModerationGroup.where(group: moderation_group).pluck(:category_id),
      ).to match_array([root.id, *children.ids])
      private_child = children.detect { |child| child.groups.ids == [moderation_group.id] }
      member_children = children.to_a - [private_child]
      expect(private_child).to be_present
      expect(member_children.size).to eq(3)
      expect(member_children).to all(have_attributes(read_restricted: true))
      expect(member_children).to all(
        satisfy { |child| child.topics.where.not(id: child.topic_id).exists? },
      )
      expect(
        Topic.where(category_id: private_child.id).where.not(id: private_child.topic_id),
      ).to exist
      expect(manager.reload).to have_attributes(admin: false, moderator: false)

      member_group.add(reader)
      moderation_group.add(moderator)
      expect(Guardian.new(reader).can_see?(root)).to eq(true)
      expect(Guardian.new(reader).can_see?(private_child)).to eq(false)
      expect(Guardian.new(moderator).can_see?(private_child)).to eq(true)
      public_topic =
        member_children.first.topics.where.not(id: member_children.first.topic_id).first
      unrelated_topic = Fabricate(:topic)
      expect(Guardian.new(moderator).can_close_topic?(public_topic)).to eq(true)
      expect(Guardian.new(moderator).can_close_topic?(unrelated_topic)).to eq(false)
      expect(Guardian.new(reader).can_close_topic?(public_topic)).to eq(false)
      urls = "/zlb-community/c/#{root.id}/dashboard.json"
      sign_in(reader)
      get urls
      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("subcategories").pluck("id")).to match_array(
        member_children.map(&:id),
      )
      sign_in(moderator)
      get urls
      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("subcategories").pluck("id")).to include(private_child.id)
    end

    it "rejects a second submission of the same name without duplicating records" do
      post "#{path}.json", params: { name: "Wiederlesen" }
      expect(response.status).to eq(201)
      expect { post "#{path}.json", params: { name: " wiederlesen " } }.not_to change {
        [Category.count, Group.count, Topic.count]
      }
      expect(response.status).to eq(409)
    end

    it "validates the name before creating records" do
      expect { post "#{path}.json", params: { name: "  " } }.not_to change {
        [Category.count, Group.count, Topic.count]
      }
      expect(response.status).to eq(422)
      expect(response.parsed_body.fetch("errors")).to be_present
    end

    it "does not provision without native category moderation enabled" do
      SiteSetting.enable_category_group_moderation = false
      expect { post "#{path}.json", params: { name: "Lesekreis" } }.not_to change {
        [Category.count, Group.count, Topic.count]
      }
      expect(response.status).to eq(422)
      expect(response.parsed_body.fetch("errors")).to eq(
        [I18n.t("zlb_community.provisioning.moderation_disabled")],
      )

      get path
      expect(response.status).to eq(200)
    end
  end
end
