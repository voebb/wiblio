import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import DiscourseRoute from "discourse/routes/discourse";

export default class ZlbCommunityCalendarRoute extends DiscourseRoute {
  @service router;

  model(params) {
    return ajax(`/zlb-community/c/${params.category_id}/calendar.json`).catch(
      () => this.router.replaceWith("/404")
    );
  }
}
