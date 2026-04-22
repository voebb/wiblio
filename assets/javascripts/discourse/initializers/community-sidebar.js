import { withPluginApi } from "discourse/lib/plugin-api";

export default {
  name: "zlb-community-sidebar",

  initialize(container) {
    const currentUser = container.lookup("service:current-user");
    const communityCategoryService = container.lookup(
      "service:community-category-service"
    );

    withPluginApi((api) => {
      // Adds a css class that conditionally shows/hides the sidebar elements
      // that are not needed
      function updateSidebarState() {
        const hasCommunityCategory =
          !!communityCategoryService?.communityCategoryId;

        document.body.classList.toggle(
          "zlb-community-sidebar-restricted",
          hasCommunityCategory
        );
      }
      updateSidebarState();

      api.onPageChange(() => {
        updateSidebarState();
      });

      api.addSidebarSection(
        (BaseCustomSidebarSection, BaseCustomSidebarSectionLink) => {
          const CommunityDashboardLink = class extends BaseCustomSidebarSectionLink {
            name = "community-dashboard";
            route = "zlbCommunityDashboard";
            title = "Dashboard/Home";
            text = "Dashboard/Home";
            prefixType = "icon";
            prefixValue = "house";

            get models() {
              return [communityCategoryService.communityCategoryId];
            }
          };

          return class extends BaseCustomSidebarSection {
            name = "community-nav";
            hideSectionHeader = true;

            get displaySection() {
              return !!communityCategoryService.communityCategoryId;
            }

            get links() {
              return [new CommunityDashboardLink()];
            }
          };
        }
      );
    });
  },
};
