# frozen_string_literal: true

module ::ZlbCommunity
  # The dashboard, group directory and management forms share roles but
  # Discourse staff do not automatically get the same rights in all three.
  class CommunityAccess
    # Prefer the first readable membership over a moderation-only fallback.
    def self.default_category(guardian)
      ids =
        CategoryCommunityGroup.where(group_id: guardian.user.groups.select(:id)).select(
          :category_id,
        )
      member = Category.secured(guardian).where(id: ids).order(:id).first
      return member if member || !SiteSetting.enable_category_group_moderation?

      Category
        .secured(guardian)
        .where(id: guardian.moderated_category_ids.to_a)
        .where(id: CategoryCommunityGroup.select(:category_id))
        .order(:id)
        .first
    end

    # A linked child is the root of a different community.
    def self.local_child?(category, root)
      category.parent_category_id == root.id && !category.category_community_group
    end

    def self.contains_category?(root, category)
      category && (category.id == root.id || local_child?(category, root))
    end

    def self.can_view?(guardian, root)
      unless guardian.authenticated? && root&.community_group && guardian.can_see_category?(root)
        return false
      end
      guardian.is_staff? || participant?(guardian, root, root.community_group)
    end

    # This supplements normal group visibility. Group ownership also implies
    # membership. Only the group's own linked category grants directory access.
    def self.can_read_directory?(guardian, group)
      return false unless SiteSetting.zlb_community_enabled? && guardian.authenticated?
      return false if !group || group.automatic? || !group.persisted?

      root = group.community_category
      return false if !root || !guardian.can_see_category?(root)
      return false if CategoryModerationGroup.exists?(group_id: group.id)

      participant?(guardian, root, group)
    end

    def self.dedicated_member_group?(group, root)
      return false if group.automatic? || group.grant_trust_level.to_i.positive?
      return false if CategoryModerationGroup.exists?(group_id: group.id)
      allowed = [root.id, *Category.where(parent_category_id: root.id).pluck(:id)]
      !CategoryGroup.where(group_id: group.id).where.not(category_id: allowed).exists?
    end

    # Always check the target category. Moderating the root alone does not
    # grant edit rights in a separately moderated child.
    def self.can_manage_category?(guardian, category)
      return false unless SiteSetting.zlb_community_enabled? && guardian.authenticated?
      return false if !category || guardian.is_silenced? || !guardian.can_see_category?(category)

      guardian.is_admin? || guardian.is_category_group_moderator?(category)
    end

    def self.participant?(guardian, root, group)
      guardian.user.in_any_groups?([group.id]) || guardian.is_category_group_moderator?(root)
    end
    private_class_method :participant?
  end
end
