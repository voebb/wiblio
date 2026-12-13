import { on } from "@ember/modifier";
import { eq } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";

const CategoryDocumentsModal = <template>
  <DModal
    class="zlb-community-category-documents"
    @closeModal={{@closeModal}}
    @title={{i18n
      "zlb_community.category_box.documents_title"
      name=@model.categoryName
    }}
  >
    <:body>
      {{#if @model.documentList.documents.length}}
        <ul>
          {{#each @model.documentList.documents as |document|}}
            <li>
              <a href={{document.post_url}} {{on "click" @closeModal}}>
                {{#if document.link_label}}
                  {{document.link_label}}
                {{else}}
                  {{document.topic_title}}
                {{/if}}
              </a>
            </li>
          {{/each}}
        </ul>
      {{/if}}
      {{#if @model.documentList.loading}}
        <p>{{i18n "loading"}}</p>
      {{else if @model.documentList.failed}}
        <p class="alert alert-error">
          {{i18n "zlb_community.category_box.documents_failed"}}
        </p>
        <DButton
          class="btn-default"
          @action={{@model.documentList.load}}
          @label="zlb_community.category_box.retry"
        />
      {{else if (eq @model.documentList.count 0)}}
        <p>{{i18n "zlb_community.category_box.documents_empty"}}</p>
      {{/if}}
    </:body>
  </DModal>
</template>;

export default CategoryDocumentsModal;
