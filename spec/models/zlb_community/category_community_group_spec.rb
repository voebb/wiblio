# frozen_string_literal: true

RSpec.describe ::ZlbCommunity::CategoryCommunityGroup do
  it { is_expected.to belong_to(:category) }
  it { is_expected.to belong_to(:group) }

  describe "database constraints" do
    fab!(:category)
    fab!(:group)
    fab!(:other_category, :category)
    fab!(:other_group, :group)

    it "enforces uniqueness of category_id" do
      described_class.create!(category:, group:)

      expect { described_class.create!(category:, group: other_group) }.to raise_error(
        ActiveRecord::RecordNotUnique,
      )
    end

    it "enforces uniqueness of group_id" do
      described_class.create!(category:, group:)

      expect { described_class.create!(category: other_category, group:) }.to raise_error(
        ActiveRecord::RecordNotUnique,
      )
    end
  end
end
