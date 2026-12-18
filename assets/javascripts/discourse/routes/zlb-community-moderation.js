import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import PreloadStore from "discourse/lib/preload-store";
import DiscourseRoute from "discourse/routes/discourse";
import { i18n } from "discourse-i18n";

export default class ZlbCommunityModerationRoute extends DiscourseRoute {
  @service router;

  titleToken() {
    return i18n("zlb_community.sidebar.review");
  }

  async model(params) {
    const id = Number(params.category_id);
    const review =
      (await PreloadStore.getAndRemove("wiblio:moderation")) ??
      (await ajax(`/zlb-community/c/${id}/review-status.json`)).review;
    return { community: { category: { id }, review } };
  }

  afterModel({ community }) {
    const { review } = community;
    if (!review?.queues?.length) {
      return this.router.replaceWith(
        "zlbCommunityDashboard",
        community.category.id
      );
    }

    if (review.can_open) {
      const queue =
        review.queues.find((item) => item.pending_count > 0) ??
        review.queues[0];
      return this.router.replaceWith("review.index", {
        queryParams: { category_id: queue.category_id },
      });
    }
  }
}
