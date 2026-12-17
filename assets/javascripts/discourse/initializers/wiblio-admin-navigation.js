import { withPluginApi } from "discourse/lib/plugin-api";

export default {
  name: "wiblio-admin-navigation",
  initialize(container) {
    if (
      !container.lookup("service:current-user")?.admin ||
      !container.lookup("service:site-settings").zlb_community_enabled
    ) {
      return;
    }
    withPluginApi((api) => {
      api.addAdminPluginConfigurationNav("wiblio", [
        {
          label: "admin.wiblio_permissions.tab",
          description: "admin.wiblio_permissions.summary",
          route: "adminPlugins.show.wiblio-permissions",
        },
      ]);
    });
  },
};
