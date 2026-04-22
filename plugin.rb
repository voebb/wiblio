# frozen_string_literal: true

# name: zlb-community
# about: Enhances Discourse with community group features.
# meta_topic_id: TODO
# version: 0.0.1
# authors: bitcrowd
# url: https://github.com/bitcrowd/zlb-community
# required_version: 2.7.0

enabled_site_setting :zlb_community_enabled

module ::ZlbCommunity
  PLUGIN_NAME = "zlb-community"
  COMMUNITY_GROUP_ID = "zlb_community_community_group_id"
end

require_relative "lib/zlb_community/engine"
register_asset "stylesheets/user_home.scss"

after_initialize do
  # Code which should run after Rails has finished booting
  register_category_custom_field_type(ZlbCommunity::COMMUNITY_GROUP_ID, :integer)

  reloadable_patch do
    Category.include(ZlbCommunity::CategoryExtension)
    Group.include(ZlbCommunity::GroupExtension)
    InvitesController.prepend(ZlbCommunity::InviteShowExtension)
    ListController.include(ZlbCommunity::RedirectToCommunity)
    UserOption.prepend(ZlbCommunity::UserOptionExtension)
  end

  on(:category_created) { |category| ZlbCommunity::SyncCommunityGroup.call(category) }

  on(:category_updated) { |category| ZlbCommunity::SyncCommunityGroup.call(category) }
end
