# frozen_string_literal: true

module ::ZlbCommunity
  class CategoryCommunityGroup < ActiveRecord::Base
    belongs_to :category
    belongs_to :group

    after_save do
      if saved_change_to_group_id? && group_id_before_last_save
        ModeratorOwnership.sync!(group_id_before_last_save)
      end
      ModeratorOwnership.sync!(group_id) if SiteSetting.zlb_community_enabled?
    end

    after_destroy do
      ModeratorOwnership.sync!(group_id)
      CommunityEmoji.new(category_id).clear!
    end
  end
end

# == Schema Information
#
# Table name: zlb_community_category_community_groups
#
#  id          :bigint           not null, primary key
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  category_id :bigint           not null
#  group_id    :bigint           not null
#
# Indexes
#
#  index_zlb_community_category_community_groups_on_category_id  (category_id) UNIQUE
#  index_zlb_community_category_community_groups_on_group_id     (group_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (category_id => categories.id)
#  fk_rails_...  (group_id => groups.id)
#
