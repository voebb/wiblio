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
      actions.each_with_object({}) do |action, decisions|
        rule = rule_for(action, target, root)
        decisions[rule.key] = !!evaluate(rule, target, root) if rule
      end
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
