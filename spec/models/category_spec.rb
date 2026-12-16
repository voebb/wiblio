# frozen_string_literal: true

RSpec.describe Category do
  it { is_expected.to have_one(:category_community_group).dependent(:destroy) }
  it { is_expected.to have_one(:community_group).through(:category_community_group) }

  describe "custom fields" do
    fab!(:category)

    context "for zlb_community_community_group_id" do
      it "allows to store an Integer for the community group ID" do
        expect(category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID]).to eq(nil)
        category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = 666

        category.save_custom_fields
        category.reload

        expect(category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID]).to eq(666)
      end

      it "casts a community group ID to an Integer" do
        category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = "666"

        category.save_custom_fields
        category.reload

        expect(category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID]).to eq(666)
      end
    end
  end

  describe "Wiblio community subcategory limit" do
    fab!(:community, :category)
    fab!(:group)
    fab!(:outside, :category)

    before do
      SiteSetting.zlb_community_enabled = true
      community.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = group.id
      community.save!
      ZlbCommunity::SyncCommunityGroup.on_category_changed(community)
      9.times { Fabricate(:category, parent_category: community) }
    end

    it "rejects a move into a full community and frees a slot when another category leaves" do
      expect(outside.update(parent_category_id: community.id)).to be(false)
      expect(outside.errors[:base]).to include(
        I18n.t("activerecord.errors.models.category.community_subcategory_limit", limit: 9),
      )
      expect(outside.reload.parent_category_id).to be_nil
      community.subcategories.first.update!(parent_category_id: nil)
      outside.update!(parent_category_id: community.id)
      expect(community.subcategories.count).to eq(9)
    end

    it "also applies to native Discourse category creation by admins" do
      admin = Fabricate(:admin)
      category =
        CategoryCreator.create(
          admin.guardian,
          { name: "Another child", color: "0088CC", parent_category_id: community.id },
        )
      expect(category).not_to be_persisted
      expect(category.errors[:base]).to include(
        I18n.t("activerecord.errors.models.category.community_subcategory_limit", limit: 9),
      )
    end

    it "keeps ordinary categories unrestricted but rejects conversion above the limit" do
      10.times { Fabricate(:category, parent_category: outside) }
      expect(outside.subcategories.count).to eq(10)
      outside.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = Fabricate(:group).id
      expect(outside.save).to be(false)
      expect(outside.errors[:base]).to include(
        I18n.t("activerecord.errors.models.category.community_subcategory_limit", limit: 9),
      )
    end
  end

  describe "validations" do
    fab!(:user)
    fab!(:group) { Fabricate(:group, full_name: "Drum Lovers Group") }

    fab!(:category) do
      Fabricate(
        :category,
        name: "Drums",
        custom_fields: {
          ZlbCommunity::COMMUNITY_GROUP_ID => group.id,
        },
      )
    end

    before { category }

    it "validates the uniqueness of the group ID across all categories" do
      expect(category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID]).to eq(group.id)

      duplicate =
        Fabricate.build(
          :category,
          user:,
          custom_fields: {
            ZlbCommunity::COMMUNITY_GROUP_ID => group.id,
          },
        )

      expect(duplicate.valid?).to eq(false)
      expect(duplicate.errors.full_messages).to include(
        "The community group Drum Lovers Group has already been assigned to the category Drums. A group can only be assigned to one community at a time.",
      )

      other_community_category =
        Fabricate.build(
          :category,
          user:,
          custom_fields: {
            ZlbCommunity::COMMUNITY_GROUP_ID => 666,
          },
        )
      expect(other_community_category.valid?).to eq(true)
    end
  end
end
