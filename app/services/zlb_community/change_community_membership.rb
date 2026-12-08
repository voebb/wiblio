# frozen_string_literal: true

module ::ZlbCommunity
  class ChangeCommunityMembership
    class Failure < StandardError
    end

    def initialize(guardian)
      @guardian = guardian
    end

    def call(category_id:, username:, member:)
      group = CommunityDirectory.new(@guardian).member_group(category_id)
      Group.transaction do
        CategoryCommunityGroup.lock.find_by!(category_id: category_id, group_id: group.id)
        @guardian.ensure_can_edit!(group)
        if CategoryModerationGroup.exists?(group_id: group.id)
          raise Failure, I18n.t("zlb_community.mcp.membership_moderation_group")
        end

        user = User.human_users.find_by_username(username.strip)
        raise Discourse::NotFound unless user

        membership = group.group_users.lock.find_by(user: user)
        raise Failure, I18n.t("zlb_community.mcp.membership_owner") if !member && membership&.owner?

        changed = membership.present? != member && update_membership(group, user, member)

        {
          category_id: category_id,
          group_id: group.id,
          username: user.username,
          member: group.group_users.exists?(user: user),
          changed: changed,
        }
      end
    rescue ActiveRecord::RecordNotFound
      raise Discourse::NotFound
    end

    private

    def update_membership(group, user, member)
      selectors = { user_ids: [user.id], require_all: true }
      if member
        GroupMemberAdder
          .add(@guardian, group, notify_users: false, **selectors)
          .fetch(:added_usernames)
          .present?
      else
        GroupMemberRemover.remove(@guardian, group, **selectors).fetch(:usernames).present?
      end
    rescue GroupMemberAdder::AlreadyMembers
      false
    rescue GroupMutations::UnknownUsers
      raise Discourse::NotFound
    end
  end
end
