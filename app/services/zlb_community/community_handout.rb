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

    def self.filename(root, post, guardian)
      authorized_data(root, post, guardian).fetch("filename")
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
      category && !post.trashed? && !post.topic.trashed? &&
        (category.id == root.id || CommunityAccess.local_child?(category, root))
    end
    private_class_method :key, :belongs_to_root?, :authorized_data
  end
end
