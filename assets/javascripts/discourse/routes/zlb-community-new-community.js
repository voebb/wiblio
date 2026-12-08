import { service } from "@ember/service";
import DiscourseRoute from "discourse/routes/discourse";
import { i18n } from "discourse-i18n";

export default class ZlbCommunityNewCommunityRoute extends DiscourseRoute {
  @service router;

  beforeModel() {
    if (!this.currentUser?.can_create_zlb_community) {
      this.router.replaceWith("/404");
    }
  }

  titleToken() {
    return i18n("zlb_community.new_community.title");
  }
}
