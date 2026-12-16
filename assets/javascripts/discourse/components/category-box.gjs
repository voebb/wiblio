import Component from "@glimmer/component";
import { action } from "@ember/object";
import icon from "discourse/helpers/d-icon";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import CategoryButton from "./category-button";

export default class CategoryBox extends Component {
  get documentCount() {
    const counts = this.args.activity.counts?.documents;
    return counts && (counts[this.args.category.id] ?? 0);
  }

  get documentLabel() {
    const count = this.documentCount;
    if (count === undefined) {
      return i18n("zlb_community.category_box.documents");
    }
    return i18n("zlb_community.category_box.document_count", {
      count: count ?? "–",
    });
  }

  get emptyDocuments() {
    return this.documentCount === 0;
  }

  get postCount() {
    const counts = this.args.activity.counts?.posts;
    return counts ? (counts[this.args.category.id] ?? 0) : "–";
  }

  @action
  showDocuments() {
    const { category, activity } = this.args;
    return activity.office.open(category.id, { categoryName: category.name });
  }

  <template>
    <div class="w-community-category-box" ...attributes>
      <CategoryButton @category={{@category}} />
      <div class="w-community-category-box__activity">
        <span class="w-community-category-box__posts">
          {{icon "copy"}}
          {{i18n "zlb_community.category_box.post_count" count=this.postCount}}
        </span>
        {{#if @activity.office.available}}
          {{#if this.emptyDocuments}}
            <span class="w-community-category-box__documents">
              {{icon "far-file-lines"}}
              {{this.documentLabel}}
            </span>
          {{else}}
            <DButton
              aria-haspopup="dialog"
              class="btn-flat w-community-category-box__documents"
              @action={{this.showDocuments}}
              @icon="far-file-lines"
              @translatedLabel={{this.documentLabel}}
            />
          {{/if}}
        {{/if}}
      </div>
    </div>
  </template>
}
