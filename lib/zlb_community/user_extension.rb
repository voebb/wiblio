# frozen_string_literal: true

module ZlbCommunity
  module UserExtension
    def can_create_zlb_community?
      Permissions.new(Guardian.new(self)).allowed?("community.create", target: self)
    end

    def default_community_category
      Permissions.new(Guardian.new(self)).default_category
    end
  end
end
