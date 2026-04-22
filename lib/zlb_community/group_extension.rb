# frozen_string_literal: true
module ZlbCommunity
  module GroupExtension
    extend ActiveSupport::Concern

    included do
      has_one :category_community_group,
              class_name: "ZlbCommunity::CategoryCommunityGroup",
              dependent: :destroy
      has_one :community_category, through: :category_community_group, source: :category
    end
  end
end
