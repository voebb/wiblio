# frozen_string_literal: true

module ::ZlbCommunity
  module CategoryExtension
    extend ActiveSupport::Concern

    included do
      has_one :category_community_group,
              class_name: "ZlbCommunity::CategoryCommunityGroup",
              dependent: :destroy
      has_one :community_group, through: :category_community_group, source: :group

      validate :validate_group_id_uniqueness

      private

      def validate_group_id_uniqueness
        group_id = custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID]
        return unless group_id

        is_duplicate =
          CategoryCustomField
            .where(name: ZlbCommunity::COMMUNITY_GROUP_ID, value: group_id.to_s)
            .where.not(category_id: id)
            .exists?

        errors.add(:base, :community_group_id_taken) if is_duplicate
      end
    end
  end
end
