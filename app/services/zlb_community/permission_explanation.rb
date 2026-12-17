# frozen_string_literal: true

module ::ZlbCommunity
  # Describe an existing inspection. The inspector alone returns the decision.
  # Never infer a more specific cause from an opaque plugin or Guardian denial.
  class PermissionExplanation
    def initialize(subject, permissions, root, category)
      @subject = subject
      @permissions = permissions
      @root = root
      @category = category
    end

    def details(rule, target, decision)
      return category_link if decision == "disabled"
      allowed = decision == "allowed"

      case rule.check
      when :view?
        dashboard(allowed)
      when :manage?, :edit?
        management(allowed)
      when :manage_members?, :member_manager?, :manage_global_blocks?
        members(rule.check, allowed)
      when :edit_member_group?, :directory_grant?
        return category_link("root_hidden") unless @subject.can_see_category?(@root)
        group_link
      when :review_queue?
        if allowed
          category_link(@subject.can_see_review_queue? ? "queue_access" : "queue_only")
        else
          visibility_issue || category_link
        end
      when :read_handout?
        handout(target, allowed)
      when :assigned_reviewer?, :claim_topic?, :review_case?, :list_assignments?, :assign_topic?,
           :assign_post?
        allowed ? category_link : visibility_issue || category_link
      else
        category_link
      end
    end

    private

    def dashboard(allowed)
      unless allowed
        return category_link("root_hidden") unless @subject.can_see_category?(@root)
        return group_link("participant_required")
      end
      return category_link("staff") if @subject.is_staff?
      # Moderation can also grant membership. Show its source first.
      return category_link("root_assigned") if @subject.is_category_group_moderator?(@root)
      group_link("member")
    end

    def visibility_issue
      return category_link("root_hidden", @root) unless @subject.can_see_category?(@root)
      unless @permissions.allowed?("community.view", target: @root)
        return group_link("participant_required")
      end
      category_link("child_hidden") unless @subject.can_see_category?(@category)
    end

    def management(allowed)
      if allowed
        return category_link("administrator") if @subject.is_admin?
        return category_link(@category == @root ? "root_assigned" : "both_assigned")
      end
      return category_link("root_hidden", @root) unless @subject.can_see_category?(@root)
      return category_link("silenced", @root) if @subject.is_silenced?
      unless CommunityAccess.can_manage_category?(@subject, @root)
        if @category != @root && @subject.is_category_group_moderator?(@category)
          return category_link("child_only", @root)
        end
        return category_link("root_required", @root)
      end
      return category_link("child_hidden") unless @subject.can_see_category?(@category)
      category_link("child_required")
    end

    def members(check, allowed)
      return group_link(@subject.is_admin? ? "administrator" : "root_assigned") if allowed
      return group_link("inactive") if !@subject.user.active? || @subject.user.suspended?
      return group_link("admin_required") if check == :manage_global_blocks? && !@subject.is_admin?
      if check == :manage_members? && @permissions.allowed?("community.manage", target: @root)
        return group_link("dedicated_group_required")
      end
      management(false)
    end

    def handout(post, allowed)
      return category_link if allowed
      # Never distinguish an absent file on an unreadable original.
      unless @permissions.allowed?("handout.read", target: post, root: @root)
        return visibility_issue || category_link
      end
      { reason: "no_handout", management: "post", path: "#{Discourse.base_path}/p/#{post.id}" }
    end

    def category_link(reason = nil, category = @category)
      { management: "category", path: "#{category.slug_url_without_id}/edit", reason: }.compact
    end

    def group_link(reason = nil)
      {
        management: "group",
        path: "#{Discourse.base_path}/g/#{@root.community_group.name}",
        reason:,
      }.compact
    end
  end
end
