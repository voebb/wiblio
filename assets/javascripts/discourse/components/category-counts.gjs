import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";

export default class CategoryCounts extends Component {
  @service appEvents;
  @service currentUser;

  @tracked result;
  #requestId = 0;
  #open = false;

  constructor() {
    super(...arguments);
    this.appEvents.on("post:created", this, this.refresh);
    this.appEvents.on("topic:created", this, this.refresh);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.appEvents.off("post:created", this, this.refresh);
    this.appEvents.off("topic:created", this, this.refresh);
  }

  get office() {
    return getOwner(this).lookup("service:office-category-documents");
  }

  @action
  toggle(event) {
    this.#open = event.currentTarget.open;
    this.refresh();
  }

  @action
  refresh() {
    const categoryId = this.args.categoryId;
    const requestId = ++this.#requestId;
    if (!this.#open || !this.currentUser || !categoryId) {
      return;
    }

    const posts = ajax(`/zlb-community/c/${categoryId}/post-counts.json`).then(
      (response) => response.counts
    );
    this.#update("posts", posts, categoryId, requestId);
    if (this.office?.available) {
      this.#update(
        "documents",
        this.office.counts(categoryId),
        categoryId,
        requestId
      );
    }
  }

  async #update(key, request, categoryId, requestId) {
    let counts;
    try {
      counts = await request;
    } catch {
      // Keep a failed request distinct from a successful empty result.
      counts = null;
    }
    if (!this.isDestroying && requestId === this.#requestId) {
      this.result = { ...this.counts, categoryId, [key]: counts };
    }
  }

  get counts() {
    if (this.result?.categoryId === this.args.categoryId) {
      return this.result;
    }
  }

  <template>{{yield this}}</template>
}
