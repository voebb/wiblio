# frozen_string_literal: true

module ::ZlbCommunity
  # The site-wide emoji registry and the public upload CDN cannot enforce community access.
  class CommunityEmoji
    LIMIT = 50
    MAX_SIDE = 128
    MAX_ENCODED_BYTES = 100_000

    STORE_PREFIX = "wiblio-community-emojis:"

    def self.reaction_id(emoji)
      emoji[/\Awce~([1-9]\d{0,18})\z/, 1]&.to_i if emoji.is_a?(String)
    end

    def self.for_chat(guardian, channel)
      return [] unless SiteSetting.zlb_community_enabled? && SiteSetting.enable_emoji?
      return [] unless guardian.can_join_chat_channel?(channel)

      roots =
        if channel.direct_message_channel?
          shared_roots(guardian, channel.chatable)
        elsif channel.category_channel?
          category = channel.chatable
          root = category.community_group ? category : category.parent_category
          CommunityAccess.can_view?(guardian, root) ? [root] : []
        else
          []
        end
      by_store = roots.index_by { |community| "#{STORE_PREFIX}#{community.id}" }
      PluginStoreRow
        .where(plugin_name: by_store.keys)
        .order(:key, :id)
        .pluck(:plugin_name, :id, :key)
        .map do |store, id, name|
          root = by_store.fetch(store)
          { id: id, name: name, category_id: root.id, community_name: root.name }
        end
    end

    def self.shared_roots(guardian, chat)
      # A staff member can inspect a group chat without being a participant.
      # Use the actual recipients, including those who muted the conversation.
      ids = chat.direct_message_users.pluck(:user_id).uniq
      return [] if ids.exclude?(guardian.user.id)

      groups =
        GroupUser
          .where(user_id: ids)
          .group(:group_id)
          .having("COUNT(DISTINCT user_id) = ?", ids.size)
          .select(:group_id)
      roots = CategoryCommunityGroup.where(group_id: groups).select(:category_id)
      Category
        .secured(guardian)
        .where(id: roots)
        .includes(:category_community_group, :category_groups)
        .select do |category|
          !category.read_restricted? ||
            category.category_groups.any? do |grant|
              grant.group_id == category.category_community_group.group_id
            end
        end
    end
    private_class_method :shared_roots

    def initialize(category_id)
      @category_id = category_id
      @rows = PluginStoreRow.where(plugin_name: "#{STORE_PREFIX}#{category_id}")
    end

    def catalog
      @rows.order(:key).pluck(:id, :key).map { |id, name| { id:, name: } }
    end

    def image(id)
      Base64.strict_decode64(find(id).value)
    end

    def add!(user, name, encoded)
      unless name.is_a?(String) && name.match?(/\A[a-z0-9][a-z0-9_-]{0,31}\z/)
        raise Discourse::InvalidParameters, I18n.t("zlb_community.emojis.invalid_name")
      end
      if Emoji.exists?(name) || Emoji.denied&.include?(name) || @rows.exists?(key: name)
        raise Discourse::InvalidParameters, I18n.t("zlb_community.emojis.taken")
      end
      if @rows.count >= LIMIT
        raise Discourse::InvalidParameters, I18n.t("zlb_community.emojis.full", limit: LIMIT)
      end

      row = @rows.create!(key: name, type_name: "String", value: sanitized_png(encoded))
      log_change(user, name, removed: false)
      { id: row.id, name: }
    end

    def remove!(user, id)
      row = find(id)
      row.destroy!
      log_change(user, row.key, removed: true)
    end

    def clear!
      @rows.delete_all
    end

    private

    def find(id)
      @rows.find_by(id:) || raise(Discourse::NotFound)
    end

    def sanitized_png(encoded)
      require "vips"
      unless encoded.is_a?(String) && encoded.bytesize <= MAX_ENCODED_BYTES
        raise Discourse::InvalidParameters, I18n.t("zlb_community.emojis.invalid_image")
      end

      bytes = Base64.strict_decode64(encoded)
      unless bytes.start_with?("\x89PNG\r\n\x1a\n".b)
        raise Discourse::InvalidParameters, I18n.t("zlb_community.emojis.invalid_image")
      end
      image = Vips::Image.pngload_buffer(bytes, access: :sequential, fail_on: :error)
      unless image.width.between?(1, MAX_SIDE) && image.height.between?(1, MAX_SIDE) &&
               image.format == :uchar
        raise Discourse::InvalidParameters, I18n.t("zlb_community.emojis.invalid_image")
      end
      Base64.strict_encode64(image.pngsave_buffer(strip: true))
    rescue Vips::Error, ArgumentError
      raise Discourse::InvalidParameters, I18n.t("zlb_community.emojis.invalid_image")
    end

    def log_change(user, name, removed:)
      StaffActionLogger.new(user).log_custom(
        "wiblio_community_emoji",
        category_id: @category_id,
        name:,
        removed:,
      )
    end
  end
end
