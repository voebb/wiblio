import { on } from "@ember/modifier";
import didUpdate from "@ember/render-modifiers/modifiers/did-update";
import { i18n } from "discourse-i18n";
import CategoryBox from "./category-box";
import CategoryCounts from "./category-counts";
import Expander from "./expander";

const CategoryExpander = <template>
  {{#if @subcategories.length}}
    <CategoryCounts @categoryId={{@communityCategoryId}} as |activity|>
      <Expander
        {{on "toggle" activity.toggle}}
        {{didUpdate activity.refresh @communityCategoryId @currentCategoryId}}
      >
        <:title>
          {{i18n "zlb_community.category.community_categories.title"}}
        </:title>
        <:content>
          <div class="w-community-grid w-community-grid--category-expander">
            {{#each @subcategories as |subcategory|}}
              <CategoryBox @category={{subcategory}} @activity={{activity}} />
            {{/each}}
          </div>
        </:content>
      </Expander>
    </CategoryCounts>
  {{/if}}
</template>;

export default CategoryExpander;
