# frozen_string_literal: true

module ::ZlbCommunity
  class CommunityManagement
    # Keep icons selected with the original 16-button chooser in the site sprite.
    LEGACY_ICONS = %w[
      book
      book-open
      bookmark
      folder
      comments
      users
      graduation-cap
      calendar-days
      lightbulb
      star
      heart
      bullhorn
      globe
      circle-info
      lock
      gear
    ].freeze

    def initialize(guardian, root, theme_id: nil)
      @theme_id = theme_id
      @guardian = guardian
      @root = root
      @permissions = Permissions.new(guardian)
      raise Discourse::InvalidAccess unless @permissions.allowed?("community.manage", target: root)
    end

    def settings
      children =
        Category
          .secured(@guardian)
          .where(parent_category_id: @root.id)
          .eager_load(:category_community_group)
          .order(:name)
      {
        subcategory_limit: CategoryExtension::SUBCATEGORY_LIMIT,
        subcategory_count: @root.subcategories.count,
        categories:
          [@root, *children].filter_map do |category|
            next unless @permissions.allowed?("category.edit", target: category, root: @root)
            {
              id: category.id,
              name: category.name,
              color: category.color,
              style_type: category.style_type,
              icon: category.icon,
              emoji: category.emoji,
            }
          end,
        custom_cover: CommunityCover.exists?(@root),
        member_operations: @permissions.member_operations(@root, web_only: true),
        blocks: CommunityMembership.new(@guardian, @root).blocks,
      }
    end

    def save_category!(params)
      @root.with_lock do
        target = params[:target_id]
        category = existing!(target) if target.present?
        authorize_write!(category)
        category ||= new_child!(params[:visibility])
        name = params.require(:name)
        color = params.require(:color)
        unless name.is_a?(String) && name.strip.length.between?(1, 50) &&
                 !name.match?(/[<>\p{Cc}]/) && color.is_a?(String) &&
                 color.match?(/\A[0-9a-f]{6}\z/i)
          raise Discourse::InvalidParameters
        end
        attrs = { name: name.strip, color: color.upcase }
        attrs.merge!(style_attributes(category, params))
        if category.color != attrs[:color] || category.new_record?
          r, g, b = color.scan(/../).map(&:hex)
          attrs[:text_color] = (299 * r + 587 * g + 114 * b) >= 145_000 ? "000000" : "FFFFFF"
        end
        creating = category.new_record?
        category.assign_attributes(attrs)
        category.custom_fields[COMMUNITY_GROUP_ID] = @root.community_group.id if category == @root
        category.save!
        logger = StaffActionLogger.new(@guardian.user)
        if creating
          CategoryModerationGroup.create!(category: category, group_id: @moderator_id)
          logger.log_category_creation(category)
          DB.after_commit do
            category.skip_publish = false
            category.publish_category
          end
        else
          logger.log_category_settings_change(category, attrs.stringify_keys)
        end
        category
      end
    end

    # Call only after taking the category locks. The request guardian may have
    # cached its moderation assignments before the transaction had to wait.
    def authorize_write!(category = nil)
      User.uncached do
        actor = User.find_by(id: @guardian.user.id)
        permissions = Permissions.new(Guardian.new(actor, @guardian.request))
        allowed =
          if category
            permissions.allowed?("category.edit", target: category, root: @root)
          else
            permissions.allowed?("community.manage", target: @root)
          end
        raise Discourse::InvalidAccess unless allowed
      end
    end

    private

    def style_attributes(category, params)
      style = params[:style_type]
      style ||= "icon" if params[:icon].present?
      case style
      when nil
        {}
      when "square"
        { style_type: "square", icon: nil, emoji: nil }
      when "icon"
        icon = params[:icon]
        return {} if category.style_type == "icon" && category.icon == icon && icon.present?
        # Use the same theme-aware catalogue as Discourse's category editor.
        unless icon.is_a?(String) && SvgSprite.picker_sprite_icon_ids(@theme_id).include?(icon)
          raise Discourse::InvalidParameters
        end
        { style_type: "icon", icon: icon, emoji: nil }
      when "emoji"
        emoji = params[:emoji]
        return {} if category.style_type == "emoji" && category.emoji == emoji && emoji.present?
        unless SiteSetting.enable_emoji? && emoji.is_a?(String) &&
                 emoji.match?(/\A[^:\s<>]{1,128}(?::t[2-6])?\z/) && Emoji.exists?(emoji)
          raise Discourse::InvalidParameters
        end
        { style_type: "emoji", icon: nil, emoji: emoji }
      else
        raise Discourse::InvalidParameters
      end
    end

    def existing!(id)
      return @root if id.to_s == @root.id.to_s
      child = Category.lock.find_by(id: id, parent_category_id: @root.id)
      raise Discourse::InvalidAccess unless child
      child
    end

    def new_child!(visibility)
      raise Discourse::InvalidParameters if %w[members moderators].exclude?(visibility)
      member_id = @root.community_group.id
      ids = @root.moderating_group_ids
      unless SiteSetting.enable_category_group_moderation? && ids.one? &&
               !ids.include?(member_id) &&
               Group.where(id: [member_id, ids.first], automatic: false).count == 2 &&
               @root.parent_category_id.nil? && SiteSetting.max_category_nesting.to_i >= 2
        raise Discourse::InvalidAccess
      end
      @moderator_id = ids.first
      permissions = { @moderator_id => :full }
      permissions[member_id] = :full if visibility == "members"
      if @root.read_restricted && (permissions.keys - @root.category_groups.pluck(:group_id)).any?
        raise Discourse::InvalidAccess
      end
      child = Category.new(parent_category: @root, user: Discourse.system_user, skip_publish: true)
      child.set_permissions(permissions)
      child
    end
  end
end
