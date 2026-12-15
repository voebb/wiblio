# frozen_string_literal: true

module ::ZlbCommunity
  # The caller locks the affected user first. After waiting for the community
  # link and membership, recheck the grant with a fresh actor. A commit from
  # another request does not invalidate this connection's query cache.
  class MembershipAuthorization < Data.define(:guardian, :community, :membership)
    def self.lock!(guardian, category_id:, group_id:, user:, operation:)
      link = CategoryCommunityGroup.lock.find_by!(category_id:, group_id:)
      membership = GroupUser.lock.find_by(group_id:, user_id: user.id)
      User.uncached do
        actor = User.find_by(id: guardian.user&.id)
        raise Discourse::InvalidAccess unless actor
        current = Guardian.new(actor, guardian.request)
        community = link.category
        unless community&.community_group&.id == group_id &&
                 Permissions.new(current).allowed?("members.#{operation}", target: community)
          raise Discourse::InvalidAccess
        end
        new(current, community, membership)
      end
    end
  end
end
