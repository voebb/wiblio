# frozen_string_literal: true

module ::ZlbCommunity
  # Scoped to one guardian. A decision about a rendered button is never reused
  # when handling a write. Specific operations still validate their own inputs.
  class Permissions
    def initialize(guardian)
      @guardian = guardian
    end

    def allowed?(action, target:, root: nil)
      !!evaluate(rule_for(action, target, root), target, root)
    end

    def for_target(actions, target:, root: nil)
      # Share identical checks for this one target and call only.
      checks = {}
      actions.each_with_object({}) do |action, decisions|
        rule = rule_for(action, target, root)
        next unless rule
        checks[rule.check] = !!evaluate(rule, target, root) unless checks.key?(rule.check)
        decisions[rule.key] = checks[rule.check]
      end
    end

    def member_operations(category, web_only: false)
      names =
        web_only ? PermissionRegistry::WEB_MEMBER_OPERATIONS : PermissionRegistry::MEMBER_OPERATIONS
      rights = for_target(names.map { |name| "members.#{name}" }, target: category)
      names.select { |name| rights["members.#{name}"] }
    end

    # Post updates need the verified community itself, not just a boolean.
    def post_root(post)
      evaluate(rule_for("post.moderate_local", post, nil), post, nil)
    end

    private

    def rule_for(action, target, root)
      rule = PermissionRegistry::RULES[action]
      return unless rule && target.is_a?(rule.target_type) && target.persisted?
      return unless rule.needs_root ? root.is_a?(Category) && root.persisted? : root.nil?
      rule
    end

    def evaluate(rule, target, root)
      return unless rule && SiteSetting.zlb_community_enabled? && @guardian.authenticated?
      send(rule.check, target, root)
    end

    def view?(category, _root)
      CommunityAccess.can_view?(@guardian, category)
    end

    def manage?(category, root)
      view?(category, root) && CommunityAccess.can_manage_category?(@guardian, category)
    end

    def active_account?
      @guardian.user.active? && !@guardian.user.suspended?
    end

    def member_manager?(category, root)
      active_account? && manage?(category, root)
    end

    def manage_members?(category, root)
      member_manager?(category, root) &&
        CommunityAccess.dedicated_member_group?(category.community_group, category)
    end

    def manage_global_blocks?(category, root)
      @guardian.is_admin? && member_manager?(category, root)
    end

    def edit_member_group?(category, root)
      active_account? && view?(category, root) && @guardian.can_edit?(category.community_group) &&
        !CategoryModerationGroup.exists?(group_id: category.community_group.id)
    end

    def directory_grant?(group, _root)
      CommunityAccess.can_read_directory?(@guardian, group)
    end

    def edit?(category, root)
      return false unless manage?(root, nil)
      return true if category == root

      category.parent_category_id == root.id && !category.category_community_group &&
        CommunityAccess.can_manage_category?(@guardian, category)
    end

    def moderation_root(post, _root)
      @guardian.wiblio_post_root(post)
    end
  end
end
