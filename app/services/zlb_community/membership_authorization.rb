# frozen_string_literal: true

module ::ZlbCommunity
  # The link's after_save callback synchronizes moderator ownership. Use its
  # lock order for every write, including acceptance of a pending invitation.
  class MembershipAuthorization < Data.define(:link, :user)
    Access = Data.define(:guardian, :community, :membership)

    def self.lock!(category_id:, user:)
      link = CategoryCommunityGroup.lock.find_by(category_id:)
      user.lock!
      new(link, user)
    end

    # A commit on another connection does not invalidate this request's cache.
    # Reload both the actor and the permission after the last lock wait.
    def authorize!(guardian, group_id:, operation:)
      raise ActiveRecord::RecordNotFound unless link && link.group_id == group_id
      membership = GroupUser.lock.find_by(group_id:, user_id: user.id)
      User.uncached do
        actor = User.find_by(id: guardian.user&.id)
        raise Discourse::InvalidAccess unless actor
        current = Guardian.new(actor, guardian.request)
        community = Category.find_by(id: link.category_id)
        unless community&.community_group&.id == group_id &&
                 Permissions.new(current).allowed?("members.#{operation}", target: community)
          raise Discourse::InvalidAccess
        end
        Access.new(current, community, membership)
      end
    end
  end
end
