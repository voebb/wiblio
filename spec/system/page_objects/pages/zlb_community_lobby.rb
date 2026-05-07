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

      def has_current_user_pill?
        page.has_css?(".qa-current-user-pill")
      end

      def has_current_user_pill_name?(name)
        expect(page).to have_css(".qa-current-user-pill .zlb-community-user-pill__name", text: name)
      end

      def has_current_user_pill_username?(name)
        expect(page).to have_css(
          ".qa-current-user-pill .zlb-community-user-pill__username",
          text: name,
        )
      end

      def click_current_user_pill
        find(".qa-current-user-pill").click
        self
      end

      def has_user_profile_modal?
        page.has_css?(
          ".zlb-community-user-profile-modal .d-modal__title-text",
          text: I18n.t("js.zlb_community.user_profile.title"),
        )
      end

      def has_no_user_profile_modal?
        page.has_no_css?(".zlb-community-user-profile-modal")
      end

      def fill_in_display_name(name)
        find(".zlb-community-user-profile-modal input[name='name']").fill_in(with: name)
        self
      end

      def upload_avatar(file_path)
        attach_file("custom-profile-upload", file_path, make_visible: true)
        self
      end

      def has_uploaded_avatar_preview?
        page.has_css?(
          ".zlb-community-user-profile-modal .zlb-community-user-pill img[src*='uploads']",
        )
      end

      def has_no_uploaded_avatar_preview?
        page.has_no_css?(
          ".zlb-community-user-profile-modal .zlb-community-user-pill img[src*='uploads']",
        )
      end

      def save_profile
        find(".zlb-community-user-profile-modal .qa-save-profile").click
        self
      end

      def cancel_profile
        find(".zlb-community-user-profile-modal .qa-cancel-profile").click
        self
      end
    end
  end
end
