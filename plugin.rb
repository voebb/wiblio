# frozen_string_literal: true

# name: zlb-community
# about: TODO
# meta_topic_id: TODO
# version: 0.0.1
# authors: Discourse
# url: TODO
# required_version: 2.7.0

enabled_site_setting :zlb_community_enabled

module ::ZlbCommunity
  PLUGIN_NAME = "zlb-community"
end

require_relative "lib/zlb_community/engine"

after_initialize do
  # Code which should run after Rails has finished booting
end
