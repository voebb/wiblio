# frozen_string_literal: true

module ::ZlbCommunity
  # The site-wide emoji registry and the public upload CDN cannot enforce community access.
  class CommunityEmoji
    LIMIT = 50
    MAX_SIDE = 128
    MAX_ENCODED_BYTES = 100_000

    def initialize(category_id)
      @category_id = category_id
      @rows = PluginStoreRow.where(plugin_name: "wiblio-community-emojis:#{category_id}")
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
