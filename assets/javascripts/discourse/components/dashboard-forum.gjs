import Component from "@glimmer/component";
import getURL from "discourse/lib/get-url";
import Category from "discourse/models/category";
import dReplaceEmoji from "discourse/ui-kit/helpers/d-replace-emoji";
import { i18n } from "discourse-i18n";
import Card from "./card.gjs";
import CategoryButton from "./category-button.gjs";

export default class DashboardForum extends Component {
  get forumUrl() {
    const categoryId = this.args.model.community?.category?.id;
    if (categoryId) {
      return this.args.model.category?.url || getURL(`/c/${categoryId}`);
    }
  }

  get subcategories() {
    const subcategories = this.args.model.subcategories || [];
    return subcategories.map(
      (subcategory) =>
        Category.findById(subcategory.id) || Category.create(subcategory)
    );
  }

  <template>
    <Card
      class="qa-dashboard-forum"
      @emoji={{dReplaceEmoji ":speech_balloon:"}}
      @href={{this.forumUrl}}
      @linkLabel={{i18n "zlb_community.sidebar.forum"}}
      @title={{i18n "zlb_community.dashboard.forum.title"}}
    >
      <:content>
        <p>{{i18n "zlb_community.dashboard.forum.subtitle"}}</p>
        {{#if this.subcategories.length}}
          <ul class="w-community-grid w-community-grid--forum" role="list">
            {{#each this.subcategories as |subcategory|}}
              <li><CategoryButton @category={{subcategory}} /></li>
            {{/each}}
          </ul>
        {{/if}}
      </:content>
    </Card>
  </template>
}
