import Service, { service } from "@ember/service";
import Category from "discourse/models/category";

const COMMUNITY_GROUP_CUSTOM_FIELD = "zlb_community_community_group_id";

export default class CommunityCategoryService extends Service {
  @service router;
  @service discovery;
  @service currentUser;

  get communityCategory() {
    return Category.findById(this.communityCategoryId);
  }

  get communityGroupName() {
    const route = this.router.currentRoute;
    if (
      route?.name === "zlbCommunityDashboard" &&
      route.attributes?.community?.group_name
    ) {
      return route.attributes.community.group_name;
    }
    if (
      route?.name?.startsWith("group.") &&
      route.parent?.attributes?.community_category_id
    ) {
      return route.parent.attributes.name;
    }
    return this.communityCategory?.community_group?.name;
  }

  get communitySubcategories() {
    return (
      Category.list()?.filter(
        (category) => category.parent_category_id === this.communityCategoryId
      ) ?? []
    );
  }

  get communityCategoryId() {
    return (
      this.#fromDashboardRoute() ??
      this.#fromCalendarRoute() ??
      this.#fromReviewRoute() ??
      this.#fromGroupRoute() ??
      this.#fromTopicRoute() ??
      this.#fromCategoryRoute() ??
      this.#fromUser()
    );
  }

  communityCategoryIdForCategory(category) {
    if (category.custom_fields?.[COMMUNITY_GROUP_CUSTOM_FIELD]) {
      return category.id;
    }

    if (category.parent_category_id) {
      // findById is a synchronous lookup in already existing client data
      const parent = Category.findById(category.parent_category_id);
      if (parent?.custom_fields?.[COMMUNITY_GROUP_CUSTOM_FIELD]) {
        return parent.id;
      }
    }

    return null;
  }

  #fromDashboardRoute() {
    if (this.router.currentRouteName !== "zlbCommunityDashboard") {
      return null;
    }
    const categoryId =
      this.router.currentRoute?.attributes?.community?.category?.id;
    return categoryId ?? null;
  }

  #fromCalendarRoute() {
    if (this.router.currentRouteName !== "zlbCommunityCalendar") {
      return null;
    }
    const categoryId = this.router.currentRoute?.attributes?.category?.id;
    return categoryId ?? null;
  }

  #fromCategoryRoute() {
    const category = this.discovery.category;
    if (!category) {
      return null;
    }

    return this.communityCategoryIdForCategory(category);
  }

  #fromGroupRoute() {
    if (!this.router.currentRouteName?.startsWith("group.")) {
      return null;
    }
    const group = this.router.currentRoute?.parent?.attributes;
    return group?.community_category_id ?? null;
  }

  #fromTopicRoute() {
    if (!this.router.currentRouteName?.startsWith("topic")) {
      return null;
    }

    const topic = this.router.currentRoute?.parent?.attributes;
    const category = topic?.category;

    return category ? this.communityCategoryIdForCategory(category) : null;
  }

  #fromReviewRoute() {
    if (!this.router.currentRouteName?.startsWith("review.")) {
      return null;
    }
    const categoryId = parseInt(
      this.router.currentRoute?.queryParams?.category_id,
      10
    );
    return !isNaN(categoryId) ? categoryId : null;
  }

  #fromUser() {
    return this.currentUser?.default_community_category_id;
  }
}
