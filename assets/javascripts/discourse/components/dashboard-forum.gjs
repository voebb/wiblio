import Component from "@glimmer/component";
import replaceEmoji from "discourse/helpers/replace-emoji";
import Category from "discourse/models/category";
import { i18n } from "discourse-i18n";
import Card from "./card";
import CategoryButton from "./category-button";

export default class DashboardForum extends Component {
  withUrl(parent_category, category) {
    category["parentCategory"] = parent_category;
    // The url is available when the category comes from the JS.
    // Here they come from the server so we build the url manually.
    category["url"] = `/c/${Category.slugFor(category)}/${category.id}`;
    return category;
  }

  <template>
    <Card
      class="qa-dashboard-forum"
      @emoji={{replaceEmoji ":speech_balloon:"}}
      @title={{i18n "zlb_community.dashboard.forum.title"}}
    >
      <:content>
        <p>{{i18n "zlb_community.dashboard.forum.subtitle"}}</p>
        <ul role="list" class="zlb-community-grid zlb-community-grid--forum">
          {{#each @model.subcategories as |subcategory|}}
            <li>
              <CategoryButton
                @category={{this.withUrl @model.community.category subcategory}}
              />
            </li>
          {{/each}}
        </ul>
      </:content>
    </Card>
  </template>
}
