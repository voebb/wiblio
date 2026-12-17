# frozen_string_literal: true

module ::ZlbCommunity
  class CommunityPostVisibility
    # Use a distinct reason so editing a flagged post cannot undo a moderator decision.
    HIDDEN_BY_MODERATOR = -1

    module Serializer
      def cooked
        unless cooked_hidden && object.hidden_reason_id == HIDDEN_BY_MODERATOR &&
                 SiteSetting.zlb_community_enabled?
          return super
        end

        I18n.t("zlb_community.hidden_by_moderator")
      end
    end

    def initialize(post)
      @post = post
    end

    def pending?
      return @pending if defined?(@pending)
      @pending = Reviewable.pending.exists?(target: @post)
    end

    def can_hide?
      # Restoring a hidden first post can relist an independently unlisted topic.
      !@post.hidden? && (!@post.is_first_post? || @post.topic.visible?) && !pending?
    end

    def can_unhide?
      @post.hidden? && !pending?
    end

    def change!(actor, hide:)
      raise Discourse::InvalidAccess unless hide ? can_hide? : can_unhide?

      @post.acting_user = actor
      if hide
        @post.hide!(
          PostActionTypeView.new.types[:notify_moderators],
          HIDDEN_BY_MODERATOR,
          custom_message: :wiblio_post_hidden,
        )
      else
        @post.unhide!
      end
    end
  end
end
