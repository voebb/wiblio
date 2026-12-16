# frozen_string_literal: true

module ::ZlbCommunity
  module CategoryExtension
    extend ActiveSupport::Concern

    SUBCATEGORY_LIMIT = 9

    included do
      has_one :category_community_group,
              class_name: "ZlbCommunity::CategoryCommunityGroup",
              dependent: :destroy
      has_one :community_group, through: :category_community_group, source: :group

      validate :validate_group_id_uniqueness
      validate :validate_community_subcategory_limit, if: :will_save_change_to_parent_category_id?
      validate :validate_new_community_capacity, on: :update

      private

      def validate_community_subcategory_limit
        return unless parent_category_id && SiteSetting.zlb_community_enabled?

        # Serialize creates and moves on the same parent, including native Discourse writes.
        root =
          Category
            .where(id: CategoryCommunityGroup.select(:category_id))
            .lock
            .find_by(id: parent_category_id)
        return unless root && Category.uncached { root.subcategories.count >= SUBCATEGORY_LIMIT }

        add_subcategory_limit_error
      end

      def validate_new_community_capacity
        unless SiteSetting.zlb_community_enabled? && custom_fields[COMMUNITY_GROUP_ID].present?
          return
        end
        return if CategoryCommunityGroup.exists?(category_id: id)
        add_subcategory_limit_error if subcategories.count > SUBCATEGORY_LIMIT
      end

      def add_subcategory_limit_error
        errors.add(
          :base,
          I18n.t(
            "activerecord.errors.models.category.community_subcategory_limit",
            limit: SUBCATEGORY_LIMIT,
          ),
        )
      end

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
