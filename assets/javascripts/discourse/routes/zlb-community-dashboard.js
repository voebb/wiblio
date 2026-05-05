import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import PreloadStore from "discourse/lib/preload-store";
import Category from "discourse/models/category";
import DiscourseRoute from "discourse/routes/discourse";

export default class ZlbCommunityDashboardRoute extends DiscourseRoute {
  @service router;
  @service search;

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

  setupController(controller, model) {
    super.setupController(...arguments);

    if (model.community?.category.id) {
      this.search.searchContext = {
        type: "category",
        id: model.community.category.id,
        category: Category.findById(model.community.category.id),
      };
    } else {
      this.search.searchContext = null;
    }
  }

  deactivate() {
    super.deactivate(...arguments);
    this.search.searchContext = null;
  }
}
