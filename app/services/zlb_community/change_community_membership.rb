# frozen_string_literal: true

module ::ZlbCommunity
  class ChangeCommunityMembership
    class Failure < StandardError
    end

    def initialize(guardian)
      @guardian = guardian
    end

    def call(category_id:, username:, member:)
      operation =
        PermissionRegistry::DIRECT_MEMBER_OPERATIONS.fetch(member) do
          raise Discourse::InvalidParameters
        end
      community = CommunityDirectory.new(@guardian).find_community(category_id)
      group = community.community_group
      # Preserve the protected-group error for its editors before looking up a user.
      unless Permissions.new(@guardian).allowed?("members.#{operation}", target: community)
        if @guardian.can_edit?(group) && CategoryModerationGroup.exists?(group_id: group.id)
          raise Failure, I18n.t("zlb_community.mcp.membership_moderation_group")
        end
        raise Discourse::InvalidAccess
      end

      Group.transaction do
        user = User.human_users.lock.find_by_username(username.strip)
        raise Discourse::NotFound unless user
        access =
          MembershipAuthorization.lock!(
            @guardian,
            category_id:,
            group_id: group.id,
            user:,
            operation:,
          )
        group = access.community.community_group
        membership = access.membership
        raise Failure, I18n.t("zlb_community.mcp.membership_owner") if !member && membership&.owner?

        changed =
          membership.present? != member && update_membership(access.guardian, group, user, member)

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

    def update_membership(guardian, group, user, member)
      selectors = { user_ids: [user.id], require_all: true }
      if member
        GroupMemberAdder
          .add(guardian, group, notify_users: false, **selectors)
          .fetch(:added_usernames)
          .present?
      else
        GroupMemberRemover.remove(guardian, group, **selectors).fetch(:usernames).present?
      end
    rescue GroupMemberAdder::AlreadyMembers
      false
    rescue GroupMutations::UnknownUsers
      raise Discourse::NotFound
    end
  end
end
