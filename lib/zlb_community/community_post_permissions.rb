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
      super ||
        (
          SiteSetting.content_localization_enabled? && authenticated? &&
            !!wiblio_post_root(post.is_a?(Post) ? post : Post.find_by(id: post))
        )
    end

    def can_localize_topic?(topic)
      super ||
        (
          SiteSetting.content_localization_enabled? && authenticated? &&
            !!wiblio_topic_root(topic.is_a?(Topic) ? topic : Topic.find_by(id: topic))
        )
    end

    private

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
