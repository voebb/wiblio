# frozen_string_literal: true

# name: wiblio
# about: Enhances Discourse with community group features.
# meta_topic_id: TODO
# version: 0.0.1
# authors: Wiblio
# url: https://github.com/voebb/wiblio
# required_version: 2.7.0

# Original by bitcrowd. Further development by enstef.

enabled_site_setting :zlb_community_enabled

register_asset "stylesheets/common/index.scss"
add_admin_route "admin.wiblio_permissions.plugin", "wiblio", use_new_show_route: true
register_asset "stylesheets/admin/community-permissions.scss", :admin
register_service_worker "push-notification-setup.js"
register_svg_icon "far-note-sticky"
register_svg_icon "door-open"
register_svg_icon "far-eye"
register_svg_icon "far-eye-slash"

module ::ZlbCommunity
  PLUGIN_NAME = "wiblio"
  COMMUNITY_GROUP_ID = "zlb_community_community_group_id"

  EVENTS_PLUGIN =
    Discourse.plugins_by_name.key?("discourse-events") ? "discourse-events" : "discourse-calendar"

  def self.events_namespace
    EVENTS_PLUGIN == "discourse-events" ? ::DiscourseEvents::Events : ::DiscoursePostEvent
  end
end

require_relative "lib/zlb_community/engine"

after_initialize do
  metadata.define_singleton_method(:about) { I18n.t("zlb_community.plugin_description") }

  ZlbCommunity::McpTools.register(self) if respond_to?(:register_mcp_tool)
  ZlbCommunity::AdminAssistant.register(self) if defined?(DiscourseAi::Agents::AdminAssistant)

  # Code which should run after Rails has finished booting
  register_category_custom_field_type(ZlbCommunity::COMMUNITY_GROUP_ID, :integer)
  register_preloaded_category_custom_fields(ZlbCommunity::COMMUNITY_GROUP_ID)

  ZlbCommunity::CommunityManagement::LEGACY_ICONS.each { |icon| register_svg_icon icon }

  reloadable_patch do
    SiteSetting.singleton_class.prepend(ZlbCommunity::SiteSettingLabels)
    if defined?(::Chat::MessageReactor) && defined?(::Chat::MessageSerializer)
      ::Chat::MessageReactor.prepend(ZlbCommunity::ChatEmojiReactions::Reactor)
      ::Chat::MessageSerializer.prepend(ZlbCommunity::ChatEmojiReactions::Serializer)
    end
    Guardian.prepend(ZlbCommunity::CommunityPostPermissions)
    BasicPostSerializer.prepend(ZlbCommunity::CommunityPostVisibility::Serializer)
    Guardian.prepend(ZlbCommunity::CommunityGroupVisibility)
    GroupManager.prepend(ZlbCommunity::CommunityJoinGuard)
    GroupUser.include(ZlbCommunity::CommunityJoinValidation)
    GroupOwnerManager.prepend(ZlbCommunity::CommunityOwnerGuard)
    CategoryModerationGroup.include(ZlbCommunity::ModerationAssignment)
    CategoryGroup.include(ZlbCommunity::CommunityGroupPermissions)
    AboutController.include(ZlbCommunity::AboutControllerExtension)
    Category.include(ZlbCommunity::CategoryExtension)
    Group.include(ZlbCommunity::GroupExtension)
    User.include(ZlbCommunity::UserExtension)
    InvitesController.prepend(ZlbCommunity::InviteShowExtension)
    InvitesController.include(ZlbCommunity::InvitesControllerExtension)
    SessionController.prepend(ZlbCommunity::SessionControllerExtension)
    ListController.include(ZlbCommunity::RedirectToCommunity)
    UserOption.prepend(ZlbCommunity::UserOptionExtension)
  end

  on_enabled_change { ZlbCommunity::ModeratorOwnership.sync_all! }

  on(:site_setting_changed) do |name|
    ZlbCommunity::ModeratorOwnership.sync_all! if name.to_s == "enable_category_group_moderation"
  end

  on(:category_created) do |category|
    ZlbCommunity::SyncCommunityGroup.on_category_changed(category)
  end

  on(:category_updated) do |category|
    ZlbCommunity::SyncCommunityGroup.on_category_changed(category)
  end

  on(:group_updated) do |group|
    if group.saved_change_to_grant_trust_level?
      ZlbCommunity::ModeratorOwnership.sync_linked_group!(group.id)
    end
  end

  on(:group_destroyed) { |group| ZlbCommunity::SyncCommunityGroup.on_group_deleted(group) }

  add_to_serializer(:post, :can_manage_community_post) do
    ZlbCommunity::Permissions.new(scope).allowed?("post.moderate_local", target: object)
  end

  add_to_serializer(:current_user, :community_inbox) do
    ZlbCommunity::CommunityMembership.inbox(object)
  end

  add_to_serializer(:current_user, :default_community_category_id) do
    object.default_community_category&.id
  end
  add_to_serializer(:current_user, :category_moderation_category_ids) do
    CategoryModerationGroup.where(group_id: object.group_ids).distinct.pluck(:category_id)
  end

  if respond_to?(:register_preloaded_data)
    register_preloaded_data("community-wide-category-ids") do |guardian|
      ZlbCommunity::CategoryCommunityGroup.community_wide_category_ids(guardian)
    end

    register_preloaded_data("review-queues") do |guardian|
      ZlbCommunity::CommunityReviewQueue.preload_sidebar(guardian)
    end
  end

  add_to_serializer(:current_user, :can_create_zlb_community) { object.can_create_zlb_community? }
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
