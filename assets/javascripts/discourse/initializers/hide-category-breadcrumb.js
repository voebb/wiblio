import { computed } from "@ember/object";
import { withPluginApi } from "discourse/lib/plugin-api";

export default {
  name: "zlb-community-hide-category-breadcrumb",

  initialize(container) {
    const siteSettings = container.lookup("service:site-settings");
    if (!siteSettings.zlb_community_enabled) {
      return;
    }

    withPluginApi((api) => {
      api.modifyClass(
        "component:bread-crumbs",
        (Superclass) =>
          class extends Superclass {
            @computed("category", "categories", "noSubcategories")
            get categoryBreadcrumbs() {
              const result = super.categoryBreadcrumbs;

              const communityCategoryService = container.lookup(
                "service:community-category-service"
              );
              const categoryId =
                this.category &&
                communityCategoryService.communityCategoryIdForCategory(
                  this.category
                );

              if (categoryId) {
                const categoryBreadcrumb = result.filter(
                  (breadcrumb) =>
                    breadcrumb.isSubcategory &&
                    breadcrumb.parentCategory.id === categoryId
                );
                return categoryBreadcrumb;
              }

              return result;
            }
          }
      );
    });
  },
};
