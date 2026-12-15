# frozen_string_literal: true

module ::ZlbCommunity
  # Only resolves the inputs for a single inspection. The same Permissions
  # rules used by the dashboard and MCP make the decision for the subject.
  class PermissionInspection
    def initialize(guardian)
      raise Discourse::InvalidAccess unless guardian.is_admin?
      @guardian = guardian
      @directory = CommunityDirectory.new(guardian)
    end

    def options
      actions =
        PermissionRegistry::RULES.values.map { |rule| { id: rule.key, scope: scope_for(rule) } }
      { actions:, communities: community_choices }
    end

    def check(permission:, username:, category_id:, child_id: nil, target_id: nil)
      rule = PermissionRegistry::RULES[permission]
      raise Discourse::NotFound unless rule && username.is_a?(String) && username.present?
      subject = @directory.subject_guardian(username.strip)
      categories = @directory.visible_categories(id_for(category_id))
      root = categories.first
      scope = scope_for(rule)
      category = root
      unless child_id.nil?
        raise Discourse::NotFound if scope == "community"
        selected = id_for(child_id)
        category = categories.drop(1).find { |item| item.id == selected }
        raise Discourse::NotFound unless category
      end

      target = resolve(rule, category, subject, target_id)
      permissions = Permissions.new(subject)
      decision =
        if disabled?(rule.key)
          "disabled"
        elsif permitted?(rule, permissions, root, target)
          "allowed"
        else
          "denied"
        end

      if %w[category.edit community.manage].include?(rule.key)
        reason = management_reason(subject, root, category, decision)
        destination = %w[child_only root_required root_hidden].include?(reason) ? root : category
        return management_link(rule, destination).merge(decision:, reason:)
      end
      management_link(rule, category).merge(decision:)
    end

    private

    def id_for(value)
      raise Discourse::NotFound unless value.is_a?(String) || value.is_a?(Integer)
      raise Discourse::NotFound unless value.to_s.match?(/\A[1-9]\d{0,17}\z/)
      value.to_i
    end

    def scope_for(rule)
      return "category" if rule.target_type == Category && rule.needs_root
      return "post" if rule.target_type == Post
      return "topic" if rule.target_type == Topic
      return "reviewable" if rule.target_type == Reviewable
      "community"
    end

    def community_choices
      roots =
        Category.secured(@guardian).joins(:community_group).preload(:community_group).order(:name)
      permissions = Permissions.new(@guardian)
      allowed = roots.select { |category| permissions.allowed?("community.view", target: category) }
      children =
        Category
          .secured(@guardian)
          .where(parent_category_id: allowed.map(&:id))
          .where
          .missing(:category_community_group)
          .order(:name)
          .group_by(&:parent_category_id)
      allowed.map do |root|
        {
          id: root.id,
          name: root.name,
          children: children.fetch(root.id, []).map { |child| { id: child.id, name: child.name } },
        }
      end
    end

    def resolve(rule, category, subject, target_id)
      case scope_for(rule)
      when "post"
        @directory.visible_post([category.id], id_for(target_id))
      when "topic"
        @directory.visible_topics([category.id]).find(id_for(target_id))
      when "reviewable"
        CommunityReviewQueue.pending_for(@guardian, [category.id]).find(id_for(target_id))
      else
        raise Discourse::NotFound unless target_id.nil?
        return subject.user if rule.target_type == User
        return category.community_group if rule.target_type == Group
        category
      end
    end

    def permitted?(rule, permissions, root, target)
      case rule.key
      when "community.default"
        permissions.default_category == root
      when "post.moderate_local"
        permissions.post_root(target) == root
      when "handout.read"
        CommunityHandout.available?(root, target, permissions)
      else
        permissions.allowed?(rule.key, target:, root: rule.needs_root ? root : nil)
      end
    end

    # These are feature availability hints, never a substitute for a grant.
    def disabled?(key)
      case key
      when "review.claim"
        SiteSetting.reviewable_claiming == "disabled"
      when "review.sidebar"
        !SiteSetting.enable_category_group_moderation?
      when "lobby.join"
        !PermanentLobby.available?
      when "logo.use", "logo.generate_qr", "logo.create_invitation"
        !Discourse.plugins_by_name["wiblio-logo-generator"]&.enabled? ||
          (key == "logo.create_invitation" && !SiteSetting.max_invites_per_day.positive?)
      when "office.modify_post"
        !Permissions.office_available?
      when "assignments.list", "assignments.change_topic", "assignments.change_post"
        !CommunityAssignments.available?
      else
        false
      end
    end

    # Explain a completed decision. No explanation can grant an action.
    def management_reason(subject, root, category, decision)
      if decision == "allowed"
        return "administrator" if subject.is_admin?
        return category == root ? "root_assigned" : "both_assigned"
      end
      return "root_hidden" unless subject.can_see_category?(root)
      return "silenced" if subject.is_silenced?
      unless CommunityAccess.can_manage_category?(subject, root)
        return "child_only" if category != root && subject.is_category_group_moderator?(category)
        return "root_required"
      end
      return "child_hidden" unless subject.can_see_category?(category)
      "child_required"
    end

    def management_link(rule, category)
      if rule.key.start_with?("members.") || rule.key == "community.view"
        { management: "group", path: "#{Discourse.base_path}/g/#{category.community_group.name}" }
      else
        { management: "category", path: "#{category.slug_url_without_id}/edit" }
      end
    end
  end
end
