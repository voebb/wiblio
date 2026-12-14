import { trustHTML } from "@ember/template";
import { withPluginApi } from "discourse/lib/plugin-api";
import DiscourseURL from "discourse/lib/url";
import Category from "discourse/models/category";
import { i18n } from "discourse-i18n";

export default {
  name: "zlb-community-sidebar",

  initialize(container) {
    const siteSettings = container.lookup("service:site-settings");
    const communityCategoryService = container.lookup(
      "service:community-category-service"
    );
    const interfaceColor = container.lookup("service:interface-color");
    const enableReview = (settings, user, categoryId) => {
      // Note that `can_review` returns FALSE when there is nothing to
      // review (= the `Reviewable` table is empty). See `can_see_review_queue?`.
      return (
        settings.enable_category_group_moderation &&
        user &&
        user.can_review &&
        user.category_moderation_category_ids.includes(categoryId)
      );
    };

    function makeSubcategoryLinkClass(BaseCustomSidebarSectionLink) {
      return class extends BaseCustomSidebarSectionLink {
        route = "discovery.category";

        constructor(subcategory, namePrefix = "subcategory") {
          super(...arguments);
          this.subcategory = subcategory;
          this.namePrefix = namePrefix;
        }

        get model() {
          return `${Category.slugFor(this.subcategory)}/${this.subcategory.id}`;
        }

        get name() {
          return `${this.namePrefix}-${this.subcategory.id}`;
        }

        get title() {
          return this.subcategory.descriptionText;
        }

        get text() {
          return this.subcategory.displayName;
        }
      };
    }

    // See frontend/discourse/app/components/light-dark-img.gjs
    // or `dark_elements_media_query` in application_helper.rb which is used
    // for the main logo on the page.
    // Discourse flips media to none/all depending on the theme, therefore we cannot
    // list both light/dark logo as source in the `picture` node.
    function getDarkMediaQuery() {
      if (interfaceColor.darkModeForced) {
        return "all";
      }
      if (interfaceColor.lightModeForced) {
        return "none";
      }
      return "(prefers-color-scheme: dark)";
    }

    withPluginApi((api) => {
      // Adds a css class that conditionally shows/hides the sidebar elements
      // that are not needed
      function updateSidebarState() {
        const hasCommunityCategory =
          !!communityCategoryService?.communityCategoryId;

        document.body.classList.toggle(
          "w-community-sidebar-restricted",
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

          const CommunityReviewLink = class extends CommunityLink {
            name = "group-moderator-review";
            title = i18n("zlb_community.sidebar.review");
            text = i18n("zlb_community.sidebar.review");
            prefixValue = "flag";
            route = "review.index";
            models = [];

            get query() {
              return {
                category_id: communityCategoryService.communityCategoryId,
              };
            }

            get currentWhen() {
              return "review";
            }
          };

          const CommunityMembersLink = class extends BaseCustomSidebarSectionLink {
            name = "community-members";
            prefixType = "icon";
            route = "group.index";
            title = i18n("zlb_community.sidebar.members");
            text = i18n("zlb_community.sidebar.members");
            prefixValue = "user-group";

            get models() {
              return [communityCategoryService.communityGroupName];
            }

            get currentWhen() {
              return "group";
            }
          };

          return class extends BaseCustomSidebarSection {
            name = "community-nav";
            hideSectionHeader = true;

            get displaySection() {
              return !!communityCategoryService.communityCategoryId;
            }

            get links() {
              const links = [new CommunityDashboardLink()];
              if (communityCategoryService.communityGroupName) {
                links.push(new CommunityMembersLink());
              }
              const currentUser = api.getCurrentUser();
              if (
                enableReview(
                  siteSettings,
                  currentUser,
                  communityCategoryService.communityCategoryId
                )
              ) {
                links.push(new CommunityReviewLink());
              }
              if (siteSettings.discourse_post_event_enabled) {
                links.push(new CommunityCalendarLink());
              }
              return links;
            }
          };
        }
      );

      api.addSidebarSection(
        (BaseCustomSidebarSection, BaseCustomSidebarSectionLink) => {
          const CommunitySubcategoryLink = makeSubcategoryLinkClass(
            BaseCustomSidebarSectionLink
          );

          return class extends BaseCustomSidebarSection {
            name = "forum";
            text = i18n("zlb_community.sidebar.forum");

            collapsedByDefault = false;

            actionsIcon = "far-note-sticky";

            get displaySection() {
              return !!communityCategoryService.communityCategoryId;
            }

            get actions() {
              const category = communityCategoryService.communityCategory;

              if (!category) {
                return [];
              }

              return [
                {
                  id: "community-category",
                  title: i18n("zlb_community.sidebar.community_category"),
                  action: () => DiscourseURL.routeTo(category.path),
                },
              ];
            }

            get links() {
              return communityCategoryService.communitySubcategories.map(
                (subcategory) =>
                  new CommunitySubcategoryLink(
                    subcategory,
                    "community-subcategory"
                  )
              );
            }
          };
        }
      );

      if (siteSettings.zlb_community_nav_category) {
        const navCategory = Category.findById(
          siteSettings.zlb_community_nav_category
        );

        api.addSidebarSection(
          (BaseCustomSidebarSection, BaseCustomSidebarSectionLink) => {
            const SubcategoryLink = makeSubcategoryLinkClass(
              BaseCustomSidebarSectionLink
            );

            return class extends BaseCustomSidebarSection {
              name = "general-nav";
              collapsedByDefault = false;

              get displaySection() {
                return (
                  !!communityCategoryService.communityCategoryId &&
                  !!navCategory
                );
              }

              get text() {
                const logo =
                  siteSettings.logo_small_dark || siteSettings.logo_small;
                if (logo && !!navCategory) {
                  const media = getDarkMediaQuery;
                  const title = `
                    <picture>
                      <source srcset="${siteSettings.logo_small_dark}" media="${media}" />
                      <img src="${siteSettings.logo_small}" width="16" height="16" alt="Site logo" class="w-community-sidebar__logo" />
                    </picture>
                    ${navCategory.displayName}
                  `;
                  return trustHTML(title);
                } else {
                  return navCategory.displayName;
                }
              }

              get links() {
                const subcategories = navCategory.subcategories ?? [];
                return subcategories.map(
                  (subcategory) => new SubcategoryLink(subcategory)
                );
              }
            };
          }
        );
      }
    });
  },
};
