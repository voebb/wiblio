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

        existing_community_group =
          CategoryCustomField
            .where(name: ZlbCommunity::COMMUNITY_GROUP_ID, value: group_id.to_s)
            .where.not(category_id: id)
            .first

        return unless existing_community_group

        existing_category = Category.find_by(id: existing_community_group.category_id)
        group_name = Group.find_by(id: group_id)&.name_full_preferred || group_id
        category_name = existing_category&.name || existing_community_group.category_id

        errors.add(
          :base,
          I18n.t(
            "activerecord.errors.models.category.community_group_id_taken",
            group_name:,
            category_name:,
          ),
        )
      end
    end
  end
end
