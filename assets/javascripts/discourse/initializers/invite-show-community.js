import { schedule } from "@ember/runloop";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { withPluginApi } from "discourse/lib/plugin-api";
import PreloadStore from "discourse/lib/preload-store";
import { cook } from "discourse/lib/text";
import { i18n } from "discourse-i18n";

export default {
  name: "zlb-invite-show-community",

  initialize() {
    withPluginApi((api) => {
      api.modifyClass("controller:invites.show", {
        pluginId: "zlb-invite-show-community",
      });

      Promise.all([
        PreloadStore.getAndRemove("invite_communities"),
        cook(i18n("zlb_community.invite.welcome_invite_markdown")),
      ])
        .then(([communities = [], welcome]) => {
          schedule("afterRender", () => {
            const form = document.querySelector(".invites-show .invite-form");
            if (
              form &&
              communities[0] &&
              !document.querySelector("[data-zlb-show-community]")
            ) {
              const community = document.createElement("p");
              community.setAttribute("data-zlb-show-community", "true");
              community.classList.add("zlb-community-your-community");
              community.innerText = `${i18n("zlb_community.invite.your_community")}: ${communities[0].name}`;
              form.parentNode.insertBefore(community, form);
            }

            const info = document.querySelector(".invites-show .invited-by");
            if (info && !document.querySelector("[data-zlb-show-welcome]")) {
              const p = document.createElement("p");
              p.setAttribute("data-zlb-show-welcome", "true");
              p.classList.add("zlb-community-welcome-text");
              p.innerHTML = welcome;
              info.parentNode.insertBefore(p, info.nextSibling);
            }
          });
        })
        .catch(popupAjaxError);
    });
  },
};
