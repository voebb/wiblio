import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import PreloadStore from "discourse/lib/preload-store";
import DiscourseRoute from "discourse/routes/discourse";

export default class ZlbCommunityDashboardRoute extends DiscourseRoute {
  @service router;

  async model(params) {
    const preloaded = await PreloadStore.getAndRemove(
      "zlb-community-dashboard"
    );

    if (preloaded) {
      return preloaded;
    }

    return ajax(`/zlb-community/c/${params.category_id}/dashboard.json`).catch(
      () => this.router.replaceWith("/404")
    );
  }
}
