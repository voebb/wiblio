# frozen_string_literal: true

module ::ZlbCommunity
  # The root's moderator groups are authoritative. Only the linked member
  # group receives owners. Never propagate ownership back to a source group.
  class ModeratorOwnership
    STORE = "wiblio-moderator-ownership"

    # The effective owner flag includes independent owners. The store below
    # tracks only the extra grants for which Wiblio is responsible.
    def self.owner?(group, user)
      group.group_users.exists?(user_id: user.id, owner: true)
    end

    def self.sync_all!
      CategoryCommunityGroup.order(:group_id).pluck(:group_id).each { |id| sync!(id) }
    end

    def self.sync_source!(group_id)
      unless SiteSetting.zlb_community_enabled? && SiteSetting.enable_category_group_moderation?
        return
      end
      roots = CategoryModerationGroup.where(group_id: group_id).select(:category_id)
      CategoryCommunityGroup
        .where(category_id: roots)
        .order(:group_id)
        .pluck(:group_id)
        .each { |id| sync!(id) }
    end

    def self.sync_category!(category_id)
      id = CategoryCommunityGroup.where(category_id: category_id).pick(:group_id)
      sync!(id) if id
    end

    def self.sync_linked_group!(group_id)
      return unless SiteSetting.zlb_community_enabled?
      sync!(group_id) if CategoryCommunityGroup.exists?(group_id: group_id)
    end

    def self.sync!(group_id)
      Group.transaction do
        group = Group.lock.find_by(id: group_id)
        if group
          new(group).reconcile!
        else
          PluginStore.remove(STORE, group_id.to_s)
        end
      end
    end

    def self.ensure_not_moderators!(group, user_ids)
      return if !SiteSetting.zlb_community_enabled? || !group || group.automatic?
      return unless CategoryCommunityGroup.exists?(group_id: group.id)
      raise Discourse::InvalidAccess if new(group).moderator_ids.intersect?(user_ids.map(&:to_i))
    end

    def initialize(group)
      @group = group
      @key = group.id.to_s
    end

    def moderator_ids
      unless SiteSetting.zlb_community_enabled? && SiteSetting.enable_category_group_moderation?
        return []
      end
      root = @group.community_category
      unless root && !root.parent_category_id &&
               CommunityAccess.dedicated_member_group?(@group, root)
        return []
      end

      sources = root.moderating_groups.where(automatic: false)
      # A derived membership must never be its own justification for seeing a private root.
      sources = sources.where(id: root.category_groups.select(:group_id)) if root.read_restricted?
      GroupUser.where(group_id: sources.select(:id)).where("user_id > 0").distinct.pluck(:user_id)
    end

    def reconcile!
      grants = PluginStore.get(STORE, @key) || {}
      desired = moderator_ids.to_set
      ids = desired.to_a | grants.keys.map(&:to_i)
      return if ids.empty?

      @logger = GroupActionLogger.new(Discourse.system_user, @group)
      users = User.where(id: ids).order(:id).lock.index_by(&:id)
      memberships = @group.group_users.where(user_id: ids).lock.index_by(&:user_id)

      # Track the exact row so a later independent rejoin is never removed.
      grants.delete_if do |key, grant|
        id = key.to_i
        row = memberships[id]
        stale = row&.id != grant[:membership_id] || !users[id]
        revoke!(row, users[id], grant[:added]) if !stale && !desired.include?(id)
        stale || !desired.include?(id)
      end
      desired.each do |id|
        next if memberships[id]&.owner? || !users[id]
        grant = promote!(users[id], memberships[id])
        grants[id.to_s] ||= grant
      end

      if grants.empty?
        PluginStore.remove(STORE, @key)
      elsif !PluginStore.set(STORE, @key, grants)
        raise ActiveRecord::RecordNotSaved
      end
    end

    private

    def promote!(user, membership)
      @group.add_owner(user)
      @logger.log_add_user_to_group(user) unless membership
      @logger.log_make_user_group_owner(user)
      {
        membership_id: membership&.id || @group.group_users.find_by!(user: user).id,
        added: !membership,
      }
    end

    def revoke!(membership, user, added)
      @logger.log_remove_user_as_group_owner(user)
      if added
        @group.remove(user)
        @logger.log_remove_user_from_group(user)
      else
        membership.update!(owner: false)
      end
    end
  end
end
