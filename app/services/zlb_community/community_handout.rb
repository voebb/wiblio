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
      unless root.community_group && belongs_to_root?(root, post) &&
               filename.match?(/\A[\w-]{1,80}\.(pdf|docx)\z/) &&
               bytes.bytesize.between?(1, 512.kilobytes)
        raise Discourse::InvalidParameters
      end

      data = { "filename" => filename, "body" => Base64.strict_encode64(bytes) }
      raise Discourse::InvalidParameters unless PluginStore.set(STORE, key(root, post), data)
    end

    def self.read(root, post, guardian)
      unless CommunityAccess.can_view?(guardian, root) && belongs_to_root?(root, post) &&
               !post.hidden? && guardian.can_see_post?(post)
        raise Discourse::NotFound
      end

      data = PluginStore.get(STORE, key(root, post))
      raise Discourse::NotFound if data.blank?
      filename = data.fetch("filename")
      [filename, TYPES.fetch(File.extname(filename)), Base64.strict_decode64(data.fetch("body"))]
    end

    def self.key(root, post)
      "#{root.id}:#{post.id}"
    end

    def self.belongs_to_root?(root, post)
      category = post&.topic&.category
      category && !post.trashed? && !post.topic.trashed? &&
        (category.id == root.id || category.parent_category_id == root.id)
    end
    private_class_method :key, :belongs_to_root?
  end
end
