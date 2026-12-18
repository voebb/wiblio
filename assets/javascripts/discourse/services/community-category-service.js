import { trackedObject } from "@ember/reactive/collections";
import Service, { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import PreloadStore from "discourse/lib/preload-store";
import Category from "discourse/models/category";

const COMMUNITY_GROUP_CUSTOM_FIELD = "zlb_community_community_group_id";

export default class CommunityCategoryService extends Service {
  @service router;
  @service discovery;
  @service currentUser;
  @service siteSettings;

  #reviews = trackedObject(PreloadStore.get("wiblio:review-queues") ?? {});
  #reviewRequest = 0;

  get #hasCommunityModel() {
    return (
      this.router.currentRouteName === "zlbCommunityDashboard" ||
      this.router.currentRouteName === "zlbCommunityModeration"
    );
  }

  get reviewStatus() {
    if (this.#hasCommunityModel) {
      return this.router.currentRoute?.attributes?.community?.review;
    }
    return this.#reviews[this.communityCategoryId];
  }

  get showEmptyReview() {
    const status = this.reviewStatus;
    return status?.can_open === false && !!status.queues?.length;
  }

  get reviewQueues() {
    const status = this.reviewStatus;
    if (!status?.can_open || !status.queues?.length) {
      return [];
    }
    // Discourse's category filter is exact. Give every nonempty category
    // its own destination, and keep just one entry when all are empty.
    const pending = status.queues.filter((queue) => queue.pending_count > 0);
    return pending.length ? pending : status.queues.slice(0, 1);
  }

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
      this.#fromCommunityRoute() ??
      this.#fromCalendarRoute() ??
      this.#fromReviewRoute() ??
      this.#fromGroupRoute() ??
      this.#fromTopicRoute() ??
      this.#fromCategoryRoute() ??
      this.#fromUser()
    );
  }

  async refreshReviewStatus() {
    const request = ++this.#reviewRequest;
    const categoryId = this.communityCategoryId;
    if (
      !categoryId ||
      !this.siteSettings.zlb_community_enabled ||
      !this.currentUser?.category_moderation_category_ids?.length
    ) {
      return;
    }
    if (this.#hasCommunityModel) {
      this.#reviews[categoryId] = this.reviewStatus;
      return;
    }

    // This hint avoids a request for ordinary accounts. Only the server
    // selects categories, counts and whether the native page is available.
    let status;
    try {
      const { review } = await ajax(
        `/zlb-community/c/${categoryId}/review-status.json`
      );
      status = review;
    } catch {
      // Do not keep a link if access was withdrawn.
    }
    if (request === this.#reviewRequest && !this.isDestroying) {
      this.#reviews[categoryId] = status;
    }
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

  #fromCommunityRoute() {
    if (!this.#hasCommunityModel) {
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
    if (!categoryId) {
      return null;
    }
    const category = Category.findById(categoryId);
    return category
      ? (this.communityCategoryIdForCategory(category) ?? categoryId)
      : categoryId;
  }

  #fromUser() {
    return this.currentUser?.default_community_category_id;
  }
}
