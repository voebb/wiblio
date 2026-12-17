# frozen_string_literal: true

module ::ZlbCommunity
  class CommunityPostHistory
    EVENTS =
      %w[owner timestamp lock unlock rebake reset timer cancel_timer hide unhide]
        .map { |key| "wiblio_#{key}" }
        .freeze

    def initialize(guardian, post)
      raise Discourse::InvalidAccess unless Permissions.new(guardian).post_root(post)
      @guardian = guardian
      @post = post
    end

    def summary
      can_review = @guardian.can_see_review_queue?
      visibility = CommunityPostVisibility.new(@post)
      {
        events: events,
        reviews: can_review && reviews.exists?,
        pending: can_review && reviews.pending.exists?,
        can_transfer: @post.user.present? && !@post.user.staff?,
        can_hide: visibility.can_hide?,
        can_unhide: visibility.can_unhide?,
        pending_post: visibility.pending?,
      }
    end

    private

    def reviews
      @reviews ||=
        Reviewable.list_for(
          @guardian.user,
          category_id: @post.topic.category_id,
          topic_id: @post.topic_id,
          status: :all,
          preload: false,
        )
    end

    # Only expose Wiblio actions on this post in its present category. Staff log
    # details can include private information and must stay in the staff log.
    def events
      UserHistory
        .where(
          action: UserHistory.actions[:custom_staff],
          custom_type: EVENTS,
          category_id: @post.topic.category_id,
          topic_id: @post.topic_id,
          post_id: @post.id,
        )
        .includes(:acting_user)
        .order(id: :desc)
        .limit(20)
        .map do |event|
          {
            operation: event.custom_type.delete_prefix("wiblio_"),
            at: event.created_at.iso8601,
            actor: event.acting_user&.username,
          }
        end
    end
  end
end
