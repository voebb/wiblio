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

  describe "validations" do
    fab!(:user)
    let(:group_id) { 123 }
    let(:category) do
      Fabricate(:category, custom_fields: { ZlbCommunity::COMMUNITY_GROUP_ID => group_id })
    end

    before { category }

    it "validates the uniqueness of the group ID across all categories" do
      expect(category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID]).to eq(group_id)

      duplicate =
        Fabricate.build(
          :category,
          user:,
          custom_fields: {
            ZlbCommunity::COMMUNITY_GROUP_ID => group_id,
          },
        )
      expect(duplicate.valid?).to eq(false)
      expect(duplicate.errors.full_messages).to include(
        "ZLB Community: Community group has already been taken.",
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
