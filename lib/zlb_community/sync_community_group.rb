# frozen_string_literal: true

module ::ZlbCommunity
  class SyncCommunityGroup
    def self.on_category_changed(category)
      group_id = category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID]

      if group_id.present?
        record = CategoryCommunityGroup.find_or_initialize_by(category: category)
        record.update!(group_id: group_id)
      else
        CategoryCommunityGroup.where(category: category).destroy_all
      end
    end

    def self.on_group_deleted(group)
      CategoryCustomField.where(name: ZlbCommunity::COMMUNITY_GROUP_ID, value: group.id).destroy_all
    end
  end
end
