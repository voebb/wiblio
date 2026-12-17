import { registerDestructor } from "@ember/destroyable";
import getURL from "discourse/lib/get-url";
import { wantsNewWindow } from "discourse/lib/intercept-click";
import { withPluginApi } from "discourse/lib/plugin-api";
import Category from "discourse/models/category";

function communityForLink(link, user) {
  const prefix = getURL("/c/");
  if (
    link.origin !== window.location.origin ||
    !link.pathname.startsWith(prefix) ||
    link.search ||
    link.hash ||
    link.hasAttribute("download") ||
    (link.target && link.target !== "_self")
  ) {
    return;
  }

  const path = link.pathname.slice(prefix.length);
  const match = path.match(/^(?:[^/]+\/)?(\d+)\/?$/);
  const category = match && Category.findById(Number(match[1]));
  const groupId = category?.community_group?.id;
  if (!groupId || category.parent_category_id) {
    return;
  }

  if (
    user.staff ||
    user.visibleGroups?.some((group) => group.id === groupId) ||
    user.category_moderation_category_ids?.includes(category.id)
  ) {
    return category;
  }
}

export default {
  name: "wiblio-community-category-entry",

  initialize(container) {
    withPluginApi((api) => {
      const user = api.getCurrentUser();
      if (
        !user ||
        !container.lookup("service:site-settings").zlb_community_enabled
      ) {
        return;
      }

      const router = container.lookup("service:router");
      const community = container.lookup("service:community-category-service");
      const openDashboard = (event) => {
        const link = event.target.closest?.("a[href]");
        if (
          !link ||
          event.altKey ||
          wantsNewWindow(event, link) ||
          link.isContentEditable ||
          community.communityCategoryId
        ) {
          return;
        }

        const category = communityForLink(link, user);
        if (category) {
          event.preventDefault();
          event.stopPropagation();
          router.transitionTo("zlbCommunityDashboard", category.id);
        }
      };

      // Sidebar LinkTo handles clicks before Discourse's delegated link handler.
      document.addEventListener("click", openDashboard, true);
      registerDestructor(router, () =>
        document.removeEventListener("click", openDashboard, true)
      );
    });
  },
};
