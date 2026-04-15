# frozen_string_literal: true
class CreateZlbCommunityCategoryCommunityGroups < ActiveRecord::Migration[8.0]
  def change
    create_table :zlb_community_category_community_groups do |t|
      t.bigint :category_id, null: false
      t.bigint :group_id, null: false
      t.timestamps
    end

    add_index :zlb_community_category_community_groups, :category_id, unique: true
    add_index :zlb_community_category_community_groups, :group_id, unique: true
    add_foreign_key :zlb_community_category_community_groups, :categories
    add_foreign_key :zlb_community_category_community_groups, :groups
  end
end
