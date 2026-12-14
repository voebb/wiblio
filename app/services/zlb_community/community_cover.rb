# frozen_string_literal: true

module ::ZlbCommunity
  # The normal public upload CDN cannot enforce community membership on reads.
  class CommunityCover
    STORE = "wiblio-community-covers"

    def self.exists?(root)
      PluginStoreRow.exists?(plugin_name: STORE, key: root.id.to_s)
    end

    def self.read(root)
      encoded = PluginStore.get(STORE, root.id.to_s)
      raise Discourse::NotFound unless encoded
      Base64.strict_decode64(encoded)
    end

    def self.save!(root, user, encoded)
      require "vips"
      if encoded.nil?
        PluginStore.remove(STORE, root.id.to_s)
      else
        unless encoded.is_a?(String) && encoded.bytesize <= 1_400_000
          raise Discourse::InvalidParameters
        end
        image = Vips::Image.jpegload_buffer(Base64.strict_decode64(encoded), access: :sequential)
        unless image.width.between?(1, 1800) && image.height.between?(1, 1000)
          raise Discourse::InvalidParameters
        end
        bytes = image.jpegsave_buffer(strip: true, Q: 87)
        unless PluginStore.set(STORE, root.id.to_s, Base64.strict_encode64(bytes))
          raise Discourse::InvalidParameters
        end
      end
      StaffActionLogger.new(user).log_custom(
        "wiblio_cover",
        category_id: root.id,
        removed: encoded.nil?,
      )
    rescue Vips::Error, ArgumentError
      raise Discourse::InvalidParameters
    end
  end
end
