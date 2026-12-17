# frozen_string_literal: true

module ::ZlbCommunity
  module ChatEmojiReactions
    # Chat validates against the public emoji registry. Keep the channel checks,
    # membership, rate limits and message bus in Chat's normal reaction path.
    module Reactor
      private

      def validate_reaction!(action, emoji)
        id = CommunityEmoji.reaction_id(emoji)
        return super unless id

        return if action == :remove
        if action != :add ||
             !CommunityEmoji.for_chat(@guardian, @chat_channel).any? { |item| item[:id] == id }
          raise Discourse::InvalidParameters
        end
      end
    end

    module Serializer
      def reactions
        result = super
        return result unless SiteSetting.zlb_community_enabled? && SiteSetting.enable_emoji?
        # Only opaque ids travel with the message. The viewer's channel catalog
        # controls which reactions resolve to images, including live updates.
        object
          .reactions
          .group_by(&:emoji)
          .each do |emoji, rows|
            next unless CommunityEmoji.reaction_id(emoji)
            users = rows.take(5).map(&:user_id)
            if users_reactions.include?(emoji) && !users.include?(scope.user.id)
              users << scope.user.id
            end
            result << {
              emoji: emoji,
              count: rows.size,
              reacted: users_reactions.include?(emoji),
              users: users.map { |id| { id: id } },
            }
          end
        result
      end
    end
  end
end
