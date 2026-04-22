# frozen_string_literal: true
module ZlbCommunity
  module UserOptionExtension
    # Do not allow the user to change this setting, since we
    # want to keep them in the community context
    def homepage
      return super unless SiteSetting.zlb_community_enabled

      "latest"
    end
  end
end
