# frozen_string_literal: true

module ::ZlbCommunity
  class CommunityMembership
    BLOCKS = "wiblio-join-blocks"
    INBOX = "wiblio-community-inbox"
    GLOBAL = "all"

    def self.check_join!(group_id, ids)
      roots = CategoryCommunityGroup.where(group_id: group_id).pluck(:category_id)
      roots |=
        CategoryModerationGroup.where(
          group_id: group_id,
          category_id: CategoryCommunityGroup.select(:category_id),
        ).pluck(:category_id)
      return if roots.empty?
      # Serialize membership and ban changes on the same account, in a stable order.
      users = User.where(id: ids).order(:id).lock.pluck(:id)
      users -= GroupUser.where(group_id: group_id, user_id: users).pluck(:user_id)
      keys = users.product(roots + [GLOBAL]).map { |pair| pair.join(":") }
      raise Discourse::InvalidAccess if PluginStoreRow.exists?(plugin_name: BLOCKS, key: keys)
    end

    def self.inbox(user)
      data = PluginStore.get(INBOX, user.id.to_s) || {}
      items =
        data
          .fetch("invitations", {})
          .filter_map do |id, invite|
            next if invite["expires"] < Time.now.to_i
            { id: id.to_i, name: invite["name"] }
          end
      {
        invitations: items,
        removed: data["removed"].present? && !user.default_community_category && !user.staff?,
      }
    end

    def self.respond!(user, id, answer)
      user.with_lock do
        data = PluginStore.get(INBOX, user.id.to_s) || {}
        if answer == "dismiss"
          data.delete("removed")
        else
          raise Discourse::InvalidParameters if %w[accept decline].exclude?(answer)
          invitation = data.fetch("invitations", {}).delete(id.to_s)
          raise Discourse::NotFound unless invitation
          if answer == "accept"
            raise Discourse::InvalidAccess if invitation["expires"] < Time.now.to_i
            root = Category.find_by(id: id)
            actor = User.find_by(id: invitation["actor"], active: true)
            unless actor && !actor.suspended? && root&.community_group&.id == invitation["group"]
              raise Discourse::InvalidAccess
            end
            new(Guardian.new(actor), root).accept!(user)
            data.delete("removed")
          end
        end
        PluginStore.set(INBOX, user.id.to_s, data)
      end
    end

    def initialize(guardian, root)
      @guardian = guardian
      @root = root
      @group = root.community_group
      @actor = guardian.user
      unless @group && CommunityAccess.can_manage_category?(guardian, root)
        raise Discourse::InvalidAccess
      end
    end

    def blocks
      rows = PluginStoreRow.where(plugin_name: BLOCKS)
      rows = rows.where("key LIKE ?", "%:#{@root.id}") unless @guardian.is_admin?
      records = rows.order(id: :desc).pluck(:value).map { |value| JSON.parse(value) }
      names = User.where(id: records.pluck("user_id")).pluck(:id, :username).to_h
      records.filter_map do |record|
        name = names[record["user_id"]]
        record.merge(username: name) if name
      end
    end

    def change!(params)
      operation = params.require(:operation)
      raise Discourse::InvalidParameters unless params[:username].is_a?(String)
      user = User.human_users.find_by_username(params[:username].strip)
      raise Discourse::NotFound unless user
      user.with_lock do
        raise Discourse::InvalidAccess if user.staff? || user == @actor
        case operation
        when "block_all", "unblock_all"
          raise Discourse::InvalidAccess unless @guardian.is_admin?
          update_block!(user, GLOBAL, operation == "block_all", params[:reason])
        when "unblock"
          update_block!(user, @root.id, false, nil)
        when "invite", "remove", "ban"
          ensure_member_group!(user)
          data = PluginStore.get(INBOX, user.id.to_s) || {}
          data["invitations"] ||= {}
          if operation == "invite"
            if @group.group_users.exists?(user: user) || user.suspended? || !user.active?
              raise Discourse::InvalidAccess
            end
            self.class.check_join!(@group.id, [user.id])
            data["invitations"][@root.id.to_s] = {
              group: @group.id,
              actor: @actor.id,
              name: @root.name,
              expires: 14.days.from_now.to_i,
            }
            notify(user, "invite", @actor.username)
          else
            raise Discourse::InvalidAccess unless @group.group_users.exists?(user: user)
            update_block!(user, @root.id, true, params[:reason]) if operation == "ban"
            removed = GroupManager.new(@group).remove([user.id])
            raise Discourse::InvalidAccess if removed.empty?
            GroupActionLogger.new(@actor, @group).bulk_log_remove_users_from_group(removed)
            data["invitations"].delete(@root.id.to_s)
            data["removed"] = true
            notify(user, "removed", @actor.username)
            User
              .where(admin: true, active: true)
              .where("id > 0")
              .find_each { |admin| notify(admin, operation, user.username) }
          end
          PluginStore.set(INBOX, user.id.to_s, data)
        else
          raise Discourse::InvalidParameters
        end
        StaffActionLogger.new(@actor).log_custom(
          "wiblio_#{operation}",
          category_id: @root.id,
          subject: user.username,
          target_user_id: user.id,
        )
      end
    end

    def accept!(user)
      ensure_member_group!(user)
      added = GroupManager.new(@group).add([user.id])
      GroupActionLogger.new(@actor, @group).bulk_log_add_users_to_group(added) if added.any?
    end

    private

    def ensure_member_group!(user)
      CategoryCommunityGroup.lock.find_by!(category_id: @root.id, group_id: @group.id)
      if !CommunityAccess.dedicated_member_group?(@group, @root) ||
           @group.group_users.exists?(user: user, owner: true) ||
           GroupUser.exists?(user: user, group_id: @root.moderating_group_ids)
        raise Discourse::InvalidAccess
      end
    end

    def update_block!(user, scope, block, reason)
      key = "#{user.id}:#{scope}"
      if block
        unless reason.is_a?(String) && reason.strip.length.between?(1, 300)
          raise Discourse::InvalidParameters
        end
        unless PluginStore.set(
                 BLOCKS,
                 key,
                 {
                   user_id: user.id,
                   scope: scope,
                   community: @root.name,
                   reason: reason.strip,
                   actor_id: @actor.id,
                   created_at: Time.now.utc.iso8601,
                 },
               )
          raise Discourse::InvalidParameters
        end
      else
        PluginStore.remove(BLOCKS, key)
      end
    end

    def notify(recipient, event, username)
      Notification.create!(
        notification_type: Notification.types[:custom],
        user_id: recipient.id,
        data: {
          message: "wiblio_membership",
          display_username: username,
          topic_title:
            I18n.t(
              "zlb_community.membership.#{event}",
              community: @root.name,
              locale: recipient.effective_locale,
            ),
        }.to_json,
      )
    end
  end
end
