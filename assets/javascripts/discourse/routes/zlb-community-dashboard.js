import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import DiscourseRoute from "discourse/routes/discourse";

export default class ZlbCommunityDashboardRoute extends DiscourseRoute {
  @service router;

  model(params) {
    return ajax(`/zlb-community/c/${params.category_id}/dashboard.json`).catch(
      () => this.router.replaceWith("/404")
    );
  }
}
