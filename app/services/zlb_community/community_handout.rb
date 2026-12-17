# frozen_string_literal: true

module ::ZlbCommunity
  # Small, operator-provided handouts never enter the public upload tree.
  class CommunityHandout
    STORE = "wiblio-community-handouts"
    TYPES = {
      ".pdf" => "application/pdf",
      ".docx" => "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
    }.freeze

    def self.store!(root, post, filename, bytes)
      unless root&.community_group && belongs_to_root?(root, post) &&
               filename.match?(/\A[\w-]{1,80}\.(pdf|docx)\z/) &&
               bytes.bytesize.between?(1, 512.kilobytes)
        raise Discourse::InvalidParameters
      end

      data = { "filename" => filename, "body" => Base64.strict_encode64(bytes) }
      raise Discourse::InvalidParameters unless PluginStore.set(STORE, key(root, post), data)
    end

    def self.read(root, post, guardian)
      data = authorized_data(root, post, guardian)
      filename = data.fetch("filename")
      [filename, TYPES.fetch(File.extname(filename)), Base64.strict_decode64(data.fetch("body"))]
    end

    # Check each original first. Only the names cross the database boundary,
    # even when an Office list contains many base64-encoded attachments.
    def self.filenames(originals, guardian)
      permissions = Permissions.new(guardian)
      keys = {}
      originals.each do |root, post|
        next unless permissions.allowed?("handout.read", target: post, root:)
        keys[key(root, post)] = [root.id, post.id]
      end
      return {} if keys.empty?

      PluginStoreRow
        .where(plugin_name: STORE, key: keys.keys, type_name: "JSON")
        .pluck(:key, Arel.sql("value::json ->> 'filename'"))
        .to_h
        .transform_keys { |stored_key| keys.fetch(stored_key) }
    end

    def self.available?(root, post, permissions)
      permissions.allowed?("handout.read", target: post, root:) &&
        PluginStoreRow.exists?(plugin_name: STORE, key: key(root, post))
    end

    def self.authorized_data(root, post, guardian)
      unless Permissions.new(guardian).allowed?("handout.read", target: post, root:)
        raise Discourse::NotFound
      end
      PluginStore.get(STORE, key(root, post)).presence || raise(Discourse::NotFound)
    end

    def self.key(root, post)
      "#{root.id}:#{post.id}"
    end

    def self.belongs_to_root?(root, post)
      category = post&.topic&.category
      CommunityAccess.contains_category?(root, category) && !post.trashed? && !post.topic.trashed?
    end
    private_class_method :key, :belongs_to_root?, :authorized_data
  end
end
