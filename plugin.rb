# frozen_string_literal: true

# name: zlb-community
# about: Enhances Discourse with community group features.
# meta_topic_id: TODO
# version: 0.0.1
# authors: bitcrowd
# url: https://github.com/bitcrowd/zlb-community
# required_version: 2.7.0

enabled_site_setting :zlb_community_enabled

register_asset "stylesheets/common/index.scss"
register_svg_icon "far-note-sticky"

module ::ZlbCommunity
  PLUGIN_NAME = "zlb-community"
  COMMUNITY_GROUP_ID = "zlb_community_community_group_id"
end

require_relative "lib/zlb_community/engine"
register_asset "stylesheets/user_home.scss"
register_asset "stylesheets/community-sidebar.scss"
register_asset "stylesheets/members.scss"

after_initialize do
  # Code which should run after Rails has finished booting
  register_category_custom_field_type(ZlbCommunity::COMMUNITY_GROUP_ID, :integer)
  register_preloaded_category_custom_fields(ZlbCommunity::COMMUNITY_GROUP_ID)

  reloadable_patch do
    Category.include(ZlbCommunity::CategoryExtension)
    Group.include(ZlbCommunity::GroupExtension)
    User.include(ZlbCommunity::UserExtension)
    InvitesController.prepend(ZlbCommunity::InviteShowExtension)
    InvitesController.include(ZlbCommunity::InvitesControllerExtension)
    ListController.include(ZlbCommunity::RedirectToCommunity)
    UserOption.prepend(ZlbCommunity::UserOptionExtension)
  end

  on(:category_created) do |category|
    ZlbCommunity::SyncCommunityGroup.on_category_changed(category)
  end

  on(:category_updated) do |category|
    ZlbCommunity::SyncCommunityGroup.on_category_changed(category)
  end

  on(:group_destroyed) { |group| ZlbCommunity::SyncCommunityGroup.on_group_deleted(group) }

  add_to_serializer(:current_user, :default_community_category_id) do
    object.default_community_category&.id
  end
  add_to_serializer(:current_user, :category_moderation_category_ids) do
    CategoryModerationGroup.where(group_id: object.group_ids).distinct.pluck(:category_id)
  end
  add_to_serializer(:current_user, :email_confirmed) { object.email_confirmed? }
  add_to_serializer(:group_show, :community_category_id) do
    object.category_community_group&.category_id
  end
  add_to_serializer(:basic_category, :community_group) do
    group = object.community_group
    return nil unless group

    { id: group.id, name: group.name }
  end
end
