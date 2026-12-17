import { withPluginApi } from "discourse/lib/plugin-api";
import CommunityEmojiPicker, {
  ChatEmojiPicker,
} from "../components/community-emoji-picker.gjs";
import decorateCommunityEmojis from "../lib/community-emoji-renderer.gjs";

export default {
  name: "wiblio-community-emojis",

  initialize(container) {
    withPluginApi((api) => {
      const settings = container.lookup("service:site-settings");
      if (
        !settings.zlb_community_enabled ||
        !settings.enable_emoji ||
        !api.getCurrentUser()
      ) {
        return;
      }

      const emojis = container.lookup("service:community-emojis");
      const button = {
        id: "w-community-emojis",
        icon: "face-grin-stars",
        title: "wiblio_emojis.title",
      };

      if (
        settings.enable_composer_picker_and_rich_chat &&
        api.registerComposerPickerTab
      ) {
        api.registerComposerPickerTab({
          ...button,
          priority: 95,
          component: CommunityEmojiPicker,
          enabled: ({ composerEvents }) =>
            composerEvents && emojis.forComposer?.emojis.length > 0,
        });
      } else {
        api.onToolbarCreate((toolbar) => {
          if (!toolbar.context?.composerEvents) {
            return;
          }
          toolbar.addButton({
            ...button,
            group: "extras",
            condition: () => emojis.forComposer?.emojis.length > 0,
            action: (event) => {
              const trigger = document.querySelector(
                ".toolbar__button.w-community-emojis"
              );
              container.lookup("service:menu").show(trigger, {
                identifier: button.id,
                component: CommunityEmojiPicker,
                modalForMobile: true,
                data: { onSelect: (code) => event.addText(code) },
              });
            },
          });
        });
      }

      api.decorateCookedElement(decorateCommunityEmojis);
      if (api.decorateChatMessage) {
        api.renderInOutlet("chat-composer-inline-buttons", ChatEmojiPicker);
        api.decorateChatMessage((element, helper, message) => {
          decorateCommunityEmojis(element, helper, message.channel);
        });
      }
    });
  },
};
