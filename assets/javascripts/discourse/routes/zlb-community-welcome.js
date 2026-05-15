import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import PreloadStore from "discourse/lib/preload-store";
import DiscourseRoute from "discourse/routes/discourse";

export default class ZlbCommunityWelcomeRoute extends DiscourseRoute {
  @service router;

  async model(params) {
    if (PreloadStore.get("zlb-community-welcome")) {
      return PreloadStore.getAndRemove("zlb-community-welcome");
    }

    return ajax(`/zlb-community/c/${params.category_id}/welcome.json`).catch(
      () => this.router.replaceWith("/404")
    );
  }

  activate() {
    document.body.classList.add("zlb-community-welcome");
  }

  deactivate() {
    document.body.classList.remove("zlb-community-welcome");
  }
}
