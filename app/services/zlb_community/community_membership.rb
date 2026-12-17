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
      User.transaction do
        if answer == "accept"
          target = MembershipAuthorization.lock!(category_id: id, user:)
        else
          user.lock!
        end
        data = PluginStore.get(INBOX, user.id.to_s) || {}
        if answer == "dismiss"
          data.delete("removed")
        else
          raise Discourse::InvalidParameters if %w[accept decline].exclude?(answer)
          invitation = data.fetch("invitations", {}).delete(id.to_s)
          raise Discourse::NotFound unless invitation
          if answer == "accept"
            raise Discourse::InvalidAccess if invitation["expires"] < Time.now.to_i
            root = target.link&.category
            actor = User.find_by(id: invitation["actor"], active: true)
            unless actor && !actor.suspended? && root&.community_group&.id == invitation["group"]
              raise Discourse::InvalidAccess
            end
            new(Guardian.new(actor), root).accept!(target)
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
      @permissions = Permissions.new(guardian)
      raise Discourse::InvalidAccess unless @permissions.allowed?("community.manage", target: root)
    end

    def blocks
      rows = PluginStoreRow.where(plugin_name: BLOCKS)
      unless @permissions.allowed?("members.read_all_blocks", target: @root)
        rows = rows.where("key LIKE ?", "%:#{@root.id}")
      end
      records = rows.order(id: :desc).pluck(:value).map { |value| JSON.parse(value) }
      names = User.where(id: records.pluck("user_id")).pluck(:id, :username).to_h
      records.filter_map do |record|
        name = names[record["user_id"]]
        record.merge(username: name) if name
      end
    end

    def change!(params)
      operation = params.require(:operation)
      if PermissionRegistry::WEB_MEMBER_OPERATIONS.exclude?(operation)
        raise Discourse::InvalidParameters
      end
      raise Discourse::InvalidParameters unless params[:username].is_a?(String)
      user = User.human_users.find_by_username(params[:username].strip)
      raise Discourse::NotFound unless user
      User.transaction do
        target = MembershipAuthorization.lock!(category_id: @root.id, user:)
        raise Discourse::InvalidAccess if user.staff? || user == @actor
        membership = authorize_change!(operation, target)
        case operation
        when "block_all", "unblock_all"
          update_block!(user, GLOBAL, operation == "block_all", params[:reason])
        when "unblock"
          update_block!(user, @root.id, false, nil)
        when "invite", "remove", "ban"
          ensure_ordinary_member!(user, membership)
          data = PluginStore.get(INBOX, user.id.to_s) || {}
          data["invitations"] ||= {}
          if operation == "invite"
            raise Discourse::InvalidAccess if membership || user.suspended? || !user.active?
            self.class.check_join!(@group.id, [user.id])
            data["invitations"][@root.id.to_s] = {
              group: @group.id,
              actor: @actor.id,
              name: @root.name,
              expires: 14.days.from_now.to_i,
            }
            notify(user, "invite", @actor.username)
          else
            raise Discourse::InvalidAccess unless membership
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

    def accept!(target)
      user = target.user
      membership = authorize_change!("invite", target)
      ensure_ordinary_member!(user, membership)
      added = GroupManager.new(@group).add([user.id])
      GroupActionLogger.new(@actor, @group).bulk_log_add_users_to_group(added) if added.any?
    end

    private

    def authorize_change!(operation, target)
      access = target.authorize!(@guardian, group_id: @group.id, operation:)
      @root = access.community
      @group = @root.community_group
      @actor = access.guardian.user
      access.membership
    rescue ActiveRecord::RecordNotFound
      raise Discourse::InvalidAccess
    end

    def ensure_ordinary_member!(user, membership)
      if membership&.owner? || GroupUser.exists?(user: user, group_id: @root.moderating_group_ids)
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
