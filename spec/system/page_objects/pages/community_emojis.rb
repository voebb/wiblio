# frozen_string_literal: true

module PageObjects
  module Pages
    class CommunityEmojis < PageObjects::Pages::Base
      def open_manager(category)
        visit("/zlb-community/c/#{category.id}/dashboard")
        find(".w-manage-community").click
        within(".w-manager__tabs") { click_button(I18n.t("js.wiblio_emojis.tab")) }
      end

      def upload(name, file)
        within(".w-emoji-manager") do
          fill_in("name", with: name)
          attach_file(file, make_visible: true)
          click_button(I18n.t("js.wiblio_emojis.upload"))
        end
      end

      def has_entry?(code)
        page.has_css?(".w-emoji-manager__item", text: code)
      end

      def delete(code)
        find(".w-emoji-manager__item", text: code).find("button").click
        PageObjects::Components::Dialog.new.click_danger
      end

      def has_no_entries?
        page.has_css?(".w-emoji-manager .alert-success") &&
          page.has_no_css?(".w-emoji-manager__item")
      end

      def open_picker(chat: false)
        find(chat ? ".chat-composer-button.--emoji" : ".insert-composer-emoji").click
      end

      def has_community_section?(code)
        page.has_css?(
          ".emoji-picker__sections-nav button:last-child[data-section='w-community'] img",
        ) { |icon| icon.evaluate_script("this.naturalWidth > 0") } &&
          page.has_css?(".emoji-picker__section:last-child.w-emoji-picker img[alt='#{code}']")
      end

      def show_section
        find(".emoji-picker__section-btn[data-section='w-community']").click
      end

      def has_visible_option?(code)
        unless page.has_css?(".emoji-picker__section-btn.active[data-section='w-community']")
          return false
        end

        page.has_css?(".w-emoji-picker__option img[alt='#{code}']") do |image|
          image.evaluate_script(<<~JS)
            (() => {
              const bounds = this.closest(".emoji-picker__scrollable-content").getBoundingClientRect();
              const option = this.getBoundingClientRect();
              return option.top >= bounds.top && option.bottom <= bounds.bottom && this.naturalWidth > 0;
            })()
          JS
        end
      end

      def search(term)
        find(".emoji-picker__filter input").fill_in(with: term)
      end

      def pick(code)
        find(".w-emoji-picker__option img[alt='#{code}']").click
      end

      def fits_on_screen?
        find(".w-emoji-manager").evaluate_script(
          "this.scrollWidth <= this.clientWidth + 1 && this.getBoundingClientRect().right <= window.innerWidth",
        )
      end

      def has_preview?(code)
        loaded_image?(".d-editor-preview", code)
      end

      def has_post_image?(code)
        loaded_image?(".topic-post", code)
      end

      def has_chat_image?(code)
        loaded_image?(".chat-message", code)
      end

      def has_plain_shortcode?(code)
        page.has_css?(".topic-post .cooked", text: code) &&
          page.has_no_css?(".topic-post .w-community-emoji")
      end

      private

      def loaded_image?(container, code)
        page.has_css?("#{container} img.w-community-emoji[alt='#{code}']") do |image|
          image.evaluate_script("this.naturalWidth > 0")
        end
      end
    end
  end
end
