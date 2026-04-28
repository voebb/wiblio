import { withPluginApi } from "discourse/lib/plugin-api";
import { i18n } from "discourse-i18n";

export default {
  name: "zlb-community-sidebar",

  initialize(container) {
    const siteSettings = container.lookup("service:site-settings");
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
          const CommunityLink = class extends BaseCustomSidebarSectionLink {
            prefixType = "icon";

            get models() {
              return [communityCategoryService.communityCategoryId];
            }
          };

          const CommunityDashboardLink = class extends CommunityLink {
            name = "community-dashboard";
            route = "zlbCommunityDashboard";
            title = i18n("zlb_community.sidebar.dashboard");
            text = i18n("zlb_community.sidebar.dashboard");
            prefixValue = "house";
          };

          const CommunityCalendarLink = class extends CommunityLink {
            name = "community-calendar";
            route = "zlbCommunityCalendar";
            title = i18n("zlb_community.sidebar.calendar");
            text = i18n("zlb_community.sidebar.calendar");
            prefixValue = "calendar-days";
          };

          return class extends BaseCustomSidebarSection {
            name = "community-nav";
            hideSectionHeader = true;

            get displaySection() {
              return !!communityCategoryService.communityCategoryId;
            }

            get links() {
              const links = [new CommunityDashboardLink()];
              if (siteSettings.discourse_post_event_enabled) {
                links.push(new CommunityCalendarLink());
              }
              return links;
            }
          };
        }
      );
    });
  },
};
