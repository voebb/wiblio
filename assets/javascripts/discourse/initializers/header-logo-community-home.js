import { withPluginApi } from "discourse/lib/plugin-api";

export default {
  name: "zlb-community-header-logo-community-home",

  initialize(container) {
    const siteSettings = container.lookup("service:site-settings");

    withPluginApi((api) => {
      api.registerHomeLogoHrefCallback((value) => {
        const currentUser = api.getCurrentUser();
        const categoryId = currentUser?.default_community_category_id;

        if (
          !siteSettings?.zlb_community_enabled ||
          !currentUser ||
          currentUser.admin ||
          currentUser.moderator ||
          !categoryId
        ) {
          return value;
        }

        return `/zlb-community/c/${categoryId}/dashboard`;
      });
    });
  },
};
