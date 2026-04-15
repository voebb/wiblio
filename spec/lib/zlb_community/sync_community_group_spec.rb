# frozen_string_literal: true

RSpec.describe ::ZlbCommunity::SyncCommunityGroup do
  fab!(:category)
  fab!(:group)

  describe ".call" do
    context "when a community group ID is set on the category" do
      before { category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = group.id }

      it "creates a new CategoryCommunityGroup record" do
        expect { described_class.call(category) }.to change(
          ZlbCommunity::CategoryCommunityGroup,
          :count,
        ).by(1)
        expect(ZlbCommunity::CategoryCommunityGroup.last).to have_attributes(group:, category:)
      end

      context "when a record already exists" do
        fab!(:other_group, :group)

        before { ZlbCommunity::CategoryCommunityGroup.create!(category:, group: other_group) }

        it "updates the group on the existing record" do
          expect { described_class.call(category) }.not_to change(
            ZlbCommunity::CategoryCommunityGroup,
            :count,
          )
          expect(ZlbCommunity::CategoryCommunityGroup.last).to have_attributes(category:, group:)
        end
      end
    end

    context "when no community group ID is set on the category" do
      it "does nothing when no record exists" do
        expect { described_class.call(category) }.not_to change(
          ZlbCommunity::CategoryCommunityGroup,
          :count,
        )
      end

      context "when a record exists" do
        before { ZlbCommunity::CategoryCommunityGroup.create!(category:, group:) }

        it "destroys the record" do
          expect { described_class.call(category) }.to change(
            ZlbCommunity::CategoryCommunityGroup,
            :count,
          ).by(-1)
        end
      end
    end
  end
end
