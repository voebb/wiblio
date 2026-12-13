import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";

export default class CategoryDocuments {
  @tracked documents = [];
  @tracked failed = false;
  @tracked loading = false;
  @tracked count;

  #categoryId;
  #nextBefore;
  #references = new Set();
  #isCurrent;

  constructor(categoryId, isCurrent) {
    this.#categoryId = categoryId;
    this.#isCurrent = isCurrent;
  }

  @action
  async load() {
    if (this.loading || this.count !== undefined || !this.#isCurrent()) {
      return;
    }

    this.loading = true;
    this.failed = false;
    try {
      do {
        const { documents, next_before } = await ajax(
          `/nextcloud-office/categories/${this.#categoryId}/document-links.json`,
          { data: this.#nextBefore ? { before: this.#nextBefore } : undefined }
        );
        if (!this.#isCurrent()) {
          return;
        }

        const unique = documents.filter(({ reference_id }) => {
          if (this.#references.has(reference_id)) {
            return false;
          }
          this.#references.add(reference_id);
          return true;
        });
        this.documents = [...this.documents, ...unique];
        this.#nextBefore = next_before;
      } while (this.#nextBefore);

      this.count = this.documents.length;
    } catch {
      this.failed = true;
    } finally {
      this.loading = false;
    }
  }
}
