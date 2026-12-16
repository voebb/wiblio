import { registerDestructor } from "@ember/destroyable";
import getURL from "discourse/lib/get-url";
import { discoveryHomepageRoute } from "discourse/lib/homepage-router-overrides";
import { withPluginApi } from "discourse/lib/plugin-api";

function isForumPage(url, from) {
  if (
    !from ||
    !/^\/(?![\\/])/.test(url) ||
    /^\/(?:admin|chat|discourse-ai|new-message)(?:[/?#]|$)/.test(url)
  ) {
    return false;
  }

  for (let route = from; route; route = route.parent) {
    if (
      [
        "discourse-ai-bot-conversations",
        "chat",
        "userPrivateMessages",
        "group.messages",
      ].includes(route.name)
    ) {
      return false;
    }
    if (route.name === "topic") {
      const type = route.attributes?.archetype;
      return Boolean(type && type !== "private_message");
    }
  }
  return true;
}

export default {
  name: "wiblio-forum-navigation",
  initialize(container) {
    withPluginApi((api) => {
      if (
        !api.container.lookup("service:site-settings").zlb_community_enabled
      ) {
        return;
      }

      // Keep Discourse's full route history intact, including private messages.
      const router = container.lookup("service:router");
      const session = container.lookup("service:session-store");
      const rememberForum = ({ from }) => {
        if (isForumPage(router.currentURL, from)) {
          session.set({ key: "wiblioForumURL", value: router.currentURL });
        }
      };
      router.on("routeWillChange", rememberForum);
      registerDestructor(router, () =>
        router.off("routeWillChange", rememberForum)
      );

      api.modifyClass(
        "component:sidebar/back-to-forum",
        (Base) =>
          class extends Base {
            get href() {
              if (
                this.args.label &&
                this.args.label !== "sidebar.back_to_forum"
              ) {
                return super.href;
              }
              const last = session.get("wiblioForumURL");
              return getURL(last || router.urlFor(discoveryHomepageRoute()));
            }
          },
        { pluginId: "wiblio-forum-navigation" }
      );
    });
  },
};
