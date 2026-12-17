# frozen_string_literal: true

module ::ZlbCommunity
  class ProvisionCommunity
    class InvalidName < StandardError
    end

    class NameTaken < StandardError
    end

    class ModerationDisabled < StandardError
    end

    SECTIONS = %i[discussion questions events moderation].freeze
    TRANSLATION = "zlb_community.provision_community"
    NAME_LENGTH = 3..50

    def self.call(name:, user:)
      new(name: name, user: user).call
    end

    def self.preview(name:, user:)
      new(name: name, user: user).preview
    end

    def self.ensure_authorized!(user)
      raise Discourse::InvalidAccess unless user&.can_create_zlb_community?
    end

    def self.moderation_enabled?
      SiteSetting.enable_category_group_moderation?
    end

    def initialize(name:, user:)
      ensure_ready!(user)

      @name = normalize_name(name)
      @user = user
      @identity = Digest::SHA256.hexdigest(@name.downcase(:fold))
      length = [SiteSetting.max_username_length, [20, SiteSetting.min_username_length].max].min
      @member_name = "zc_#{@identity}"[0, length]
      @moderator_name = "zm_#{@identity}"[0, length]
    end

    def preview
      raise NameTaken if name_taken?

      {
        name: @name,
        member_group_name: @member_name,
        moderation_group_name: @moderator_name,
        sections: sections.map { |section| section.except(:description, :starter_topic_body) },
        ready: true,
      }
    end

    def call
      DistributedMutex.synchronize("zlb_community_provision_#{@identity}") do
        # A request can wait here while the operator loses a group or the site
        # disables moderation. Never grant ownership from the pre-lock user.
        Permissions.with_current_actor(Guardian.new(@user)) do |actor|
          ensure_ready!(actor.user)
          @user = actor.user
        end
        raise NameTaken if name_taken?

        Category.transaction do
          members = create_group(@member_name, @name)
          moderators =
            create_group(@moderator_name, I18n.t("#{TRANSLATION}.moderators", name: @name))
          community_permissions = { members.id => :full, moderators.id => :full }

          root =
            create_category(
              @name,
              I18n.t("#{TRANSLATION}.welcome"),
              community_permissions,
            ) { |category| category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = members.id }
          # The existing category-created callback also runs this idempotent sync after commit.
          SyncCommunityGroup.on_category_changed(root)

          children =
            sections.map do |section|
              permissions =
                section.fetch(:moderation_only) ? { moderators.id => :full } : community_permissions
              child =
                create_category(
                  section.fetch(:name),
                  section.fetch(:description),
                  permissions,
                  parent: root,
                )
              create_starter_topic(child, section)
              child
            end

          categories = [root, *children]
          categories.each do |category|
            CategoryModerationGroup.create!(category: category, group: moderators)
          end

          DB.after_commit do
            categories.each do |category|
              category.skip_publish = false
              category.publish_category
            end
          end

          root
        end
      rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
        raise NameTaken if name_taken?
        raise
      end
    end

    private

    def ensure_ready!(user)
      self.class.ensure_authorized!(user)
      raise ModerationDisabled unless self.class.moderation_enabled?
    end

    def sections
      SECTIONS.map do |section|
        translations = I18n.t("#{TRANSLATION}.sections.#{section}")
        {
          name: translations.fetch(:name),
          description: translations.fetch(:description),
          moderation_only: section == :moderation,
          read_restricted: true,
          starter_topic_title: translations.fetch(:title),
          starter_topic_body: translations.fetch(:body),
        }
      end
    end

    def normalize_name(name)
      raise InvalidName unless name.is_a?(String) && name.valid_encoding?

      normalized = name.unicode_normalize(:nfkc).gsub(/[[:space:]]+/, " ").strip
      if !NAME_LENGTH.cover?(normalized.length) || !normalized.match?(/[[:alnum:]]/) ||
           normalized.match?(/[\p{C}<>]/)
        raise InvalidName
      end
      normalized
    end

    def name_taken?
      Category.where(parent_category_id: nil).where("LOWER(name) = LOWER(?)", @name).exists? ||
        Group.where(name: [@member_name, @moderator_name]).exists? ||
        User.where(username_lower: [@member_name, @moderator_name]).exists?
    end

    def create_group(name, full_name)
      group =
        Group.create!(
          name: name,
          full_name: full_name,
          visibility_level: Group.visibility_levels[:members],
          members_visibility_level: Group.visibility_levels[:members],
          allow_membership_requests: false,
          public_admission: false,
        )
      group.add_owner(@user)
      group
    end

    def create_category(name, description, permissions, parent: nil)
      category =
        Category.new(
          name: name,
          description: description,
          parent_category: parent,
          # Core authors the generated category definition with this user.
          user: Discourse.system_user,
          skip_publish: true,
        )
      category.set_permissions(permissions)
      yield category if block_given?
      category.save!
      category
    end

    def create_starter_topic(category, section)
      PostCreator.create!(
        Discourse.system_user,
        category: category.id,
        title: section.fetch(:starter_topic_title),
        raw: section.fetch(:starter_topic_body),
        import_mode: true,
      )
    rescue ActiveRecord::RecordNotSaved => error
      post = Post.new
      post.errors.add(:base, error.message)
      raise ActiveRecord::RecordInvalid.new(post)
    end
  end
end
