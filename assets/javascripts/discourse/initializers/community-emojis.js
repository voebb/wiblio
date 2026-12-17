import { withPluginApi } from "discourse/lib/plugin-api";
import CommunityChatReactions from "../components/community-chat-reactions.gjs";
import CommunityEmojiPicker, {
  ChatEmojiContext,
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

      api.renderAfterWrapperOutlet(
        "emoji-picker-filter-container",
        CommunityEmojiPicker
      );
      api.decorateCookedElement(decorateCommunityEmojis);
      if (api.decorateChatMessage) {
        api.renderInOutlet("chat-composer-inline-buttons", ChatEmojiContext);
        api.renderInOutlet("chat-message-after", CommunityChatReactions);
        api.decorateChatMessage((element, helper, message) => {
          decorateCommunityEmojis(element, helper, message.channel);
        });
      }
    });
  },
};
