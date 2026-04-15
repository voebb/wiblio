# frozen_string_literal: true
class AddUniqueIndexForCommunityGroupIdOnCategoryCustomFields < ActiveRecord::Migration[8.0]
  def change
    add_index :category_custom_fields,
              :value,
              unique: true,
              where: "name = 'zlb_community_community_group_id'",
              name: "idx_category_custom_fields_unique_community_group_id"
  end
end
