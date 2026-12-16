import { concat } from "@ember/helper";
import CategoryIcon from "./category-icon";

const CategoryButton = <template>
  <a
    class="w-community-category-button"
    href={{@category.url}}
    aria-labelledby={{concat "zlb-category-button-name-" @category.id}}
    ...attributes
  >
    <CategoryIcon
      @category={{@category}}
      class="w-community-category-button__emoji"
    />
    <span
      id={{concat "zlb-category-button-name-" @category.id}}
    >{{@category.name}}</span>
    {{#if @category.description_text}}
      <div class="w-community-category-button__description">
        {{@category.description_text}}
      </div>
    {{/if}}
  </a>
</template>;

export default CategoryButton;
