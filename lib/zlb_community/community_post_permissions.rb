# frozen_string_literal: true

module ::ZlbCommunity
  module CommunityPostPermissions
    def wiblio_post_root(post)
      unless post && !post.trashed? && post.post_type == Post.types[:regular] &&
               post.user_id.to_i.positive?
        return
      end
      root = wiblio_topic_root(post.topic)
      root if root && can_see_post?(post)
    end

    def can_see_hidden_post?(post)
      super || (post.hidden? && !!wiblio_post_root(post))
    end

    def can_lock_post?(post)
      super || !!wiblio_post_root(post)
    end

    def can_wiki?(post)
      super || (!!wiblio_post_root(post) && !post.hidden? && !post.locked?)
    end

    def can_localize_post?(post)
      return super unless wiblio_localization_enabled?

      post = Post.find_by(id: post) unless post.is_a?(Post)
      super(post) || !!wiblio_post_root(post) || wiblio_editable_wiki?(post)
    end

    def can_localize_topic?(topic)
      return super unless wiblio_localization_enabled?

      topic = Topic.find_by(id: topic) unless topic.is_a?(Topic)
      return true if super(topic) || wiblio_topic_root(topic)

      # The composer saves a first post translation and its translated title together.
      can_see_topic?(topic) && wiblio_editable_wiki?(topic.first_post)
    end

    private

    def wiblio_localization_enabled?
      SiteSetting.zlb_community_enabled? && SiteSetting.content_localization_enabled? &&
        authenticated?
    end

    def wiblio_editable_wiki?(post)
      return false unless post&.wiki? && !post.trashed? && !post.hidden?

      can_see_post?(post) && can_edit_post?(post)
    end

    def wiblio_topic_root(topic)
      return unless SiteSetting.zlb_community_enabled? && authenticated? && topic
      return if topic.trashed? || topic.archetype != Archetype.default
      return unless is_admin? || moderated_category_ids.include?(topic.category_id)
      category = topic.category
      unless CommunityAccess.can_manage_category?(self, category) &&
               category.topic_id != topic.id && can_see_topic?(topic)
        return
      end
      @wiblio_roots ||= {}
      unless @wiblio_roots.key?(category.id)
        root = category.community_group ? category : category.parent_category
        @wiblio_roots[category.id] = root if root&.community_group && can_see_category?(root)
        @wiblio_roots[category.id] ||= nil
      end
      @wiblio_roots[category.id]
    end
  end
end
