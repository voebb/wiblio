# frozen_string_literal: true

module PageObjects
  module Pages
    class ZlbCommunityLobby < PageObjects::Pages::Base
      def visit(category_id, event_id)
        page.visit("/zlb-community/c/#{category_id}/event/#{event_id}/lobby")
        self
      end

      def has_join_overlay?
        page.has_css?(".qa-lobby-join")
      end

      def has_no_join_overlay?
        page.has_no_css?(".qa-lobby-join")
      end

      def has_join_title?(text)
        page.has_css?(".qa-lobby-join-title", text:)
      end

      def enter
        find(".qa-lobby-join-enter").click
        self
      end

      def has_no_chat_composer?
        page.has_no_css?(".chat-composer__input-container")
      end

      def has_chat_composer?
        page.has_css?(".chat-composer__input-container")
      end

      def has_participant_badge?
        page.has_css?(".zlb-community-badge")
      end

      def has_leave_button?
        page.has_css?(".qa-lobby-back-to-event")
      end

      def click_leave_button
        find(".qa-lobby-back-to-event").click
        self
      end

      def has_leave_modal?
        page.has_css?(
          ".d-modal .d-modal__title-text",
          text: I18n.t("js.zlb_community.chat.leave.title"),
        )
      end

      def confirm_leave
        find(".qa-leave-lobby-confirm").click
        self
      end
    end
  end
end
