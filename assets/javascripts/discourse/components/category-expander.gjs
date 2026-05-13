import { i18n } from "discourse-i18n";
import CategoryButton from "./category-button";
import Expander from "./expander";

const CategoryExpander = <template>
  {{#if @subcategories.length}}
    <Expander>
      <:title>
        {{i18n "zlb_community.category.community_categories.title"}}
      </:title>
      <:content>
        <div class="zlb-community-grid zlb-community-grid--category-expander">
          {{#each @subcategories as |subcategory|}}
            <CategoryButton @category={{subcategory}} />
          {{/each}}
        </div>
      </:content>
    </Expander>
  {{/if}}
</template>;

export default CategoryExpander;
