# frozen_string_literal: true

module ::ZlbCommunity
  class CategoryCommunityGroup < ActiveRecord::Base
    belongs_to :category
    belongs_to :group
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
