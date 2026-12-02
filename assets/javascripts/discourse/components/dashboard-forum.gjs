import Component from "@glimmer/component";
import replaceEmoji from "discourse/helpers/replace-emoji";
import getURL from "discourse/lib/get-url";
import Category from "discourse/models/category";
import { i18n } from "discourse-i18n";
import Card from "./card";
import CategoryButton from "./category-button";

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
      @emoji={{replaceEmoji ":speech_balloon:"}}
      @title={{i18n "zlb_community.dashboard.forum.title"}}
      @href={{this.forumUrl}}
      @linkLabel={{i18n "zlb_community.sidebar.forum"}}
    >
      <:content>
        <p>{{i18n "zlb_community.dashboard.forum.subtitle"}}</p>
        <ul role="list" class="zlb-community-grid zlb-community-grid--forum">
          {{#each this.subcategories as |subcategory|}}
            <li>
              <CategoryButton @category={{subcategory}} />
            </li>
          {{/each}}
        </ul>
      </:content>
    </Card>
  </template>
}
