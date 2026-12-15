# frozen_string_literal: true

module ::ZlbCommunity
  class CommunityPostsController < ::ApplicationController
    requires_plugin PLUGIN_NAME
    before_action :ensure_logged_in

    def show
      post = Post.find_by(id: params[:post_id], topic_id: params.require(:topic_id))
      response.headers["Cache-Control"] = "private, no-store"
      render json: CommunityPostHistory.new(guardian, post).summary
    end

    def update
      Post.transaction do
        @topic = Topic.lock.find_by(id: params.require(:topic_id))
        @post = Post.lock.find_by(id: params[:post_id], topic_id: @topic.id) if @topic
        @root = Permissions.new(guardian).post_root(@post)
        raise Discourse::InvalidAccess unless @root
        @logger = StaffActionLogger.new(current_user)
        operation = params.require(:operation)
        case operation
        when "owner"
          transfer!
        when "timestamp"
          retime!
        when "lock"
          PostLocker.new(@post, current_user).lock
        when "unlock"
          PostLocker.new(@post, current_user).unlock
        when "unhide"
          unless @post.hidden? && !Reviewable.pending.exists?(target: @post)
            raise Discourse::InvalidAccess
          end
          @post.acting_user = current_user
          @post.unhide!
        when "rebake"
          @post.rebake!(invalidate_oneboxes: true, invalidate_broken_images: true)
        when "reset"
          @topic.reset_bumped_at
        when "timer", "cancel_timer"
          timer!(operation)
        else
          raise Discourse::InvalidParameters
        end
        @logger.log_custom(
          "wiblio_#{operation}",
          topic_id: @topic.id,
          post_id: @post.id,
          category_id: @topic.category_id,
          previous_value: @previous,
          new_value: @updated,
        )
      end
      render json: success_json
    rescue ActiveRecord::RecordInvalid => e
      render_json_error(e.record)
    end

    private

    def transfer!
      username = params.require(:username)
      raise Discourse::InvalidParameters unless username.is_a?(String)
      target = User.human_users.find_by_username(username.strip)
      raise Discourse::NotFound unless target
      target_guardian = Guardian.new(target)
      if !@post.user || @post.user.staff? ||
           @post.user_id.to_s != params.require(:author_id).to_s || target.staff? ||
           !target.active? || target.suspended? || target.id == @post.user_id ||
           !Permissions.new(target_guardian).allowed?("community.view", target: @root) ||
           !target_guardian.can_see_post?(@post)
        raise Discourse::InvalidAccess
      end
      @previous = @post.user.username
      @updated = target.username
      PostOwnerChanger.new(
        post_ids: [@post.id],
        topic_id: @topic.id,
        new_owner: target,
        acting_user: current_user,
      ).change_owner!
    end

    def retime!
      raise Discourse::InvalidAccess unless @post.is_first_post?
      @previous = @topic.created_at
      @updated = timestamp
      raise Discourse::InvalidParameters if @updated.future?
      TopicTimestampChanger.new(topic: @topic, timestamp: @updated.to_f).change!
      @logger.log_topic_timestamps_changed(@topic, @updated, @previous)
    end

    def timer!(operation)
      existing = TopicTimer.lock.find_by(timerable_id: @topic.id, public_type: true)
      raise Discourse::InvalidAccess if existing && existing.status_type != TopicTimer.types[:close]
      if operation == "timer"
        @updated = timestamp
        raise Discourse::InvalidParameters unless @updated.future?
      end
      @topic.set_or_create_timer(TopicTimer.types[:close], @updated&.iso8601, by_user: current_user)
      @topic.save!
    end

    def timestamp
      seconds = params.require(:timestamp)
      unless seconds.is_a?(Integer) && seconds.between?(0, 4_102_444_800)
        raise Discourse::InvalidParameters
      end
      Time.zone.at(seconds)
    end
  end
end
