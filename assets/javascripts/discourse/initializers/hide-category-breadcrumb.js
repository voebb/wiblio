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
            get categoryBreadcrumbs() {
              const breadcrumbs = super.categoryBreadcrumbs;
              const category = this.args?.category ?? this.category;
              if (!category) {
                return breadcrumbs;
              }
              const communityCategoryService = container.lookup(
                "service:community-category-service"
              );
              const categoryId =
                communityCategoryService.communityCategoryIdForCategory(
                  category
                );
              if (!categoryId) {
                return breadcrumbs;
              }
              return breadcrumbs.filter(
                (breadcrumb) =>
                  breadcrumb.isSubcategory &&
                  breadcrumb.parentCategory.id === categoryId
              );
            }
          }
      );
    });
  },
};
