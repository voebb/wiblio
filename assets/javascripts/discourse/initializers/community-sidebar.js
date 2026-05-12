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

          const CommunityMembersLink = class extends CommunityLink {
            name = "community-members";
            route = "group.index";
            title = i18n("zlb_community.sidebar.members");
            text = i18n("zlb_community.sidebar.members");
            prefixValue = "user-group";

            get model() {
              const category = communityCategoryService.communityCategory;
              return category?.community_group?.name;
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
              const links = [
                new CommunityDashboardLink(),
                new CommunityMembersLink(),
              ];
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
          const CommunitySubcategoryLink = class extends BaseCustomSidebarSectionLink {
            route = "discovery.category";

            constructor(subcategory) {
              super(...arguments);
              this.subcategory = subcategory;
            }

            get model() {
              return `${Category.slugFor(this.subcategory)}/${this.subcategory.id}`;
            }

            get name() {
              return `community-subcategory-${this.subcategory.id}`;
            }

            get title() {
              return this.subcategory.descriptionText;
            }

            get text() {
              return this.subcategory.displayName;
            }
          };

          return class extends BaseCustomSidebarSection {
            name = "forum";
            text = i18n("zlb_community.sidebar.forum");

            displaySection = true;

            collapsedByDefault = true;

            actionsIcon = "far-note-sticky";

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
                (subcategory) => new CommunitySubcategoryLink(subcategory)
              );
            }
          };
        }
      );

      api.addSidebarSection(
        (BaseCustomSidebarSection, BaseCustomSidebarSectionLink) => {
          const PlatformNewsLink = class extends BaseCustomSidebarSectionLink {
            name = "platform-news-path";
            href = siteSettings.zlb_community_platform_news_url;
            title = "Platform-News";
            text = i18n("zlb_community.general_nav.platform_news");
          };

          const SupportLink = class extends BaseCustomSidebarSectionLink {
            name = "support-path";
            href = siteSettings.zlb_community_support_url;
            title = "Support";
            text = i18n("zlb_community.general_nav.support");
          };

          const FeedbackLink = class extends BaseCustomSidebarSectionLink {
            name = "feedback-path";
            href = siteSettings.zlb_community_feedback_url;
            title = "Feedback";
            text = i18n("zlb_community.general_nav.feedback");
          };

          return class extends BaseCustomSidebarSection {
            name = "general-nav";
            collapsedByDefault = false;

            darkMediaQuery = () => {
              // See frontend/discourse/app/components/light-dark-img.gjs
              // or `dark_elements_media_query` in application_helper.rb which is used
              // for the main logo on the page.
              // Discourse flips media to none/all depending on the theme, therefore we cannot
              // list both light/dark logo as source in the `picture` node.
              if (interfaceColor.darkModeForced) {
                return "all";
              } else if (interfaceColor.lightModeForced) {
                return "none";
              } else {
                return "(prefers-color-scheme: dark)";
              }
            };

            get displaySection() {
              return !!communityCategoryService.communityCategoryId;
            }

            get text() {
              const logo =
                siteSettings.logo_small_dark || siteSettings.logo_small;
              if (logo) {
                const media = this.darkMediaQuery();
                const title = `
                  <picture>
                    <source srcset="${siteSettings.logo_small_dark}" media="${media}" />
                    <img src="${siteSettings.logo_small}" width="16" height="16" alt="Site logo" class="zlb-community-sidebar__logo" />
                  </picture>
                  ${siteSettings.title}
                `;
                return trustHTML(title);
              } else {
                return siteSettings.title;
              }
            }

            get links() {
              return [
                ...(siteSettings.zlb_community_platform_news_url !== ""
                  ? [new PlatformNewsLink()]
                  : []),
                ...(siteSettings.zlb_community_support_url !== ""
                  ? [new SupportLink()]
                  : []),
                ...(siteSettings.zlb_community_feedback_url !== ""
                  ? [new FeedbackLink()]
                  : []),
              ];
            }
          };
        }
      );
    });
  },
};
