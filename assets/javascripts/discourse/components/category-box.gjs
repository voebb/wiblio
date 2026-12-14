import Component from "@glimmer/component";
import { action } from "@ember/object";
import icon from "discourse/helpers/d-icon";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import CategoryButton from "./category-button";

export default class CategoryBox extends Component {
  get documentLabel() {
    const counts = this.args.activity.counts?.documents;
    if (counts === undefined) {
      return i18n("zlb_community.category_box.documents");
    }
    const count = counts ? (counts[this.args.category.id] ?? 0) : "–";
    return i18n("zlb_community.category_box.document_count", { count });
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
          <DButton
            aria-haspopup="dialog"
            class="btn-flat w-community-category-box__documents"
            @action={{this.showDocuments}}
            @icon="far-file-lines"
            @translatedLabel={{this.documentLabel}}
          />
        {{/if}}
      </div>
    </div>
  </template>
}
