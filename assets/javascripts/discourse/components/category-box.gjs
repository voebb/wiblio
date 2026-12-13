import Component from "@glimmer/component";
import { cached } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import icon from "discourse/helpers/d-icon";
import DButton from "discourse/ui-kit/d-button";
import dObserveIntersection from "discourse/ui-kit/modifiers/d-observe-intersection";
import { i18n } from "discourse-i18n";
import CategoryDocuments from "../lib/category-documents";
import CategoryButton from "./category-button";
import CategoryDocumentsModal from "./modal/category-documents";

export default class CategoryBox extends Component {
  @service currentUser;
  @service modal;
  @service site;
  @service siteSettings;

  @cached
  get documentList() {
    const categoryId = this.args.category.id;
    if (
      !this.currentUser ||
      !this.siteSettings.nextcloud_office_enabled ||
      !this.site.nextcloud_office_origin ||
      !categoryId
    ) {
      return;
    }

    return new CategoryDocuments(
      categoryId,
      () => !this.isDestroying && this.args.category.id === categoryId
    );
  }

  get documentLabel() {
    const count = this.documentList?.count;
    return count === undefined
      ? i18n("zlb_community.category_box.documents")
      : i18n("zlb_community.category_box.document_count", { count });
  }

  get postCount() {
    return this.args.category.post_count ?? 0;
  }

  @action
  loadVisibleDocuments(entry) {
    if (entry.isIntersecting && !this.documentList?.failed) {
      this.documentList?.load();
    }
  }

  @action
  showDocuments() {
    const documentList = this.documentList;
    documentList.load();
    this.modal.show(CategoryDocumentsModal, {
      model: { categoryName: this.args.category.name, documentList },
    });
  }

  <template>
    <div class="zlb-community-category-box" ...attributes>
      <CategoryButton @category={{@category}} />
      <div class="zlb-community-category-box__activity">
        <span class="zlb-community-category-box__posts">
          {{icon "copy"}}
          {{i18n "zlb_community.category_box.post_count" count=this.postCount}}
        </span>
        {{#if this.documentList}}
          <DButton
            aria-haspopup="dialog"
            class="btn-flat zlb-community-category-box__documents"
            @action={{this.showDocuments}}
            @icon="far-file-lines"
            @translatedLabel={{this.documentLabel}}
            {{dObserveIntersection this.loadVisibleDocuments threshold=0}}
          />
        {{/if}}
      </div>
    </div>
  </template>
}
