# frozen_string_literal: true

describe ZlbCommunity do
  describe "user serializer extension #category_moderation_category_ids" do
    fab!(:user)
    fab!(:group) { Fabricate(:group, full_name: "Spargel lovers moderation group") }
    fab!(:other_group) { Fabricate(:group, full_name: "Spargel lovers") }
    fab!(:another_group) { Fabricate(:group, full_name: "Woodworkers moderators") }
    fab!(:category)
    fab!(:other_category, :category)
    let(:serializer) { CurrentUserSerializer.new(user, scope: Guardian.new(user)) }

    before do
      Fabricate(:category_moderation_group, group:, category:)
      Fabricate(:category_moderation_group, group:, category: other_category)
      Fabricate(:category_moderation_group, group: another_group)
    end

    context "when user belongs to no groups" do
      it "returns an empty array" do
        expect(serializer.category_moderation_category_ids).to eq([])
      end
    end

    context "when the user belongs to a group" do
      before { GroupUser.create(user:, group: other_group) }

      it "returns an empty array" do
        expect(serializer.category_moderation_category_ids).to eq([])
      end
    end

    context "when the user belongs to a category moderation group" do
      before do
        GroupUser.create(user:, group: other_group)
        GroupUser.create(user:, group:)
      end

      it "returns the list of category ids" do
        # `group` moderates two categories
        expect(serializer.category_moderation_category_ids).to include(
          category.id,
          other_category.id,
        )
      end
    end
  end

  describe "basic category serializer extension #community_group" do
    fab!(:category)
    fab!(:group)
    let(:serializer) { BasicCategorySerializer.new(category) }

    it "returns nil if the category doesn't have a community_group" do
      expect(serializer.community_group).to be_nil
    end

    context "when the community group exists" do
      before { ::ZlbCommunity::CategoryCommunityGroup.create(category:, group:) }

      it "serializes the group id and name" do
        expect(serializer.community_group).to eq(id: group.id, name: group.name)
      end
    end
  end
end
