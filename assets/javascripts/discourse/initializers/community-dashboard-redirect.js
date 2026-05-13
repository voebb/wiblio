import { withPluginApi } from "discourse/lib/plugin-api";

export default {
  name: "zlb-community-dashboard-redirect",

  initialize() {
    withPluginApi((api) => {
      api.modifyClass(
        "route:discovery.index",
        (Superclass) =>
          class extends Superclass {
            beforeModel(transition) {
              const siteSettings = this.siteSettings;
              const currentUser = this.currentUser;

              const categoryId = currentUser?.default_community_category_id;

              const shouldRedirectToDashboard =
                siteSettings.zlb_community_enabled &&
                categoryId &&
                currentUser &&
                !currentUser.admin &&
                !currentUser.moderator;

              if (shouldRedirectToDashboard) {
                return this.router.replaceWith(
                  "zlbCommunityDashboard",
                  categoryId
                );
              }

              return super.beforeModel(transition);
            }
          },
        { pluginId: "zlb-community-dashboard-redirect" }
      );
    });
  },
};
