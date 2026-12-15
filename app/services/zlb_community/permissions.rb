# frozen_string_literal: true

module ::ZlbCommunity
  # Scoped to one guardian. A decision about a rendered button is never reused
  # when handling a write. Specific operations still validate their own inputs.
  class Permissions
    # Role and visibility lookups can be cached on both Guardian and the SQL
    # connection. A grant checked before a lock wait is insufficient for writes.
    def self.with_current_actor(guardian)
      User.uncached do
        user = User.find_by(id: guardian.user&.id, active: true)
        raise Discourse::InvalidAccess unless user && !user.suspended?
        current = Guardian.new(user, guardian.request)
        yield current, new(current)
      end
    end

    def self.office_available?
      Discourse.plugins_by_name["discourse-nextcloud-office"]&.enabled? &&
        defined?(::DiscourseNextcloudOffice::CloudActionPolicy) &&
        defined?(::DiscourseNextcloudOffice::Configuration) &&
        ::DiscourseNextcloudOffice::Configuration.current.ready?
    end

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

    # Resolve the selected target once, using the same check as the boolean report.
    def default_category
      user = @guardian.user
      evaluate(rule_for("community.default", user, nil), user, nil)
    end

    def lobby_event_id(category)
      evaluate(rule_for("lobby.join", category, nil), category, nil)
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

    def create_community?(user, _root)
      user == @guardian.user && active_account? &&
        (
          @guardian.is_admin? ||
            @guardian.user.in_any_groups?(SiteSetting.zlb_community_creation_allowed_groups_map)
        )
    end

    def entry_category(user, _root)
      return unless user == @guardian.user && active_account? && !@guardian.is_staff?

      CommunityAccess.default_category(@guardian)
    end

    def permanent_lobby(category, _root)
      PermanentLobby.visible_id(category, @guardian) if active_account?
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

    def in_community?(category, root)
      view?(root, nil) && CommunityAccess.contains_category?(root, category) &&
        (category.id == root.id || @guardian.can_see_category?(category))
    end

    def assigned_reviewer?(category, root)
      in_community?(category, root) && @guardian.is_category_group_moderator?(category)
    end

    def review_queue?(category, root)
      in_community?(category, root) &&
        (@guardian.is_staff? || @guardian.is_category_group_moderator?(category))
    end

    def claim_topic?(topic, root)
      active_account? && !topic.private_message? && review_queue?(topic.category, root) &&
        @guardian.can_claim_reviewable_topic?(topic)
    end

    def review_case?(reviewable, root)
      active_account? && reviewable.pending? && review_queue?(reviewable.category, root) &&
        @guardian.can_see_review_queue? &&
        CommunityReviewQueue.pending_for(@guardian, [reviewable.category_id]).exists?(
          id: reviewable.id,
        )
    end

    def list_assignments?(community, root)
      CommunityAssignments.available? && view?(community, root) &&
        (SiteSetting.assigns_public || @guardian.can_assign?)
    end

    def assign_topic?(topic, root)
      active_account? && CommunityAssignments.available? && topic &&
        in_community?(topic.category, root) && @guardian.can_assign?(topic) &&
        @guardian.discoverable_topic_scope(Topic.listable_topics.where(deleted_at: nil)).exists?(
          id: topic.id,
        )
    end

    def assign_post?(post, root)
      assign_topic?(post.topic, root) && @guardian.can_assign?(post) &&
        @guardian.filter_visible_posts(Post.where(deleted_at: nil), topic: post.topic).exists?(
          id: post.id,
        )
    end

    def read_handout?(post, root)
      topic = post.topic
      active_account? && topic && !topic.trashed? && !post.trashed? && !post.hidden? &&
        in_community?(topic.category, root) && @guardian.can_see_post?(post)
    end

    # Discourse owns the guardian. Optional plugins supply their policies at
    # request time, so neither plugin has to be loaded when Wiblio boots.
    def logo_community(category)
      return unless active_account? && Discourse.plugins_by_name["wiblio-logo-generator"]&.enabled?
      category.category_community_group
    end

    def use_logo?(category, _root)
      community = logo_community(category)
      community && @guardian.respond_to?(:can_use_wiblio_community_logo?) &&
        @guardian.can_use_wiblio_community_logo?(community)
    end

    def generate_qr?(category, _root)
      community = logo_community(category)
      community && @guardian.respond_to?(:can_generate_wiblio_community_qr?) &&
        @guardian.can_generate_wiblio_community_qr?(community)
    end

    def create_qr_invitation?(category, _root)
      community = logo_community(category)
      community && @guardian.respond_to?(:can_create_wiblio_community_invitation?) &&
        @guardian.can_create_wiblio_community_invitation?(community)
    end

    def modify_office_post?(post, root)
      unless active_account? && self.class.office_available? && root.community_group &&
               CommunityAccess.contains_category?(root, post.topic&.category)
        return false
      end
      # A child-only moderator may edit this post without being a member
      # of the parent community. Office owns the actual edit decision.
      ::DiscourseNextcloudOffice::CloudActionPolicy.new(
        @guardian.user,
        guardian: @guardian,
      ).can_modify_post?(post)
    end

    def edit?(category, root)
      return false unless manage?(root, nil)
      return true if category == root

      CommunityAccess.local_child?(category, root) &&
        CommunityAccess.can_manage_category?(@guardian, category)
    end

    def moderation_root(post, _root)
      @guardian.wiblio_post_root(post)
    end
  end
end
