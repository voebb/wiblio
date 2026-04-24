import { concat } from "@ember/helper";
import categoryVariables from "discourse/helpers/category-variables";
import icon from "discourse/helpers/d-icon";
import replaceEmoji from "discourse/helpers/replace-emoji";
import { eq } from "discourse/truth-helpers";

const CategoryIcon = <template>
  <span
    class="zlb-community-category-icon zlb-community-category-icon--{{@category.style_type}}"
    style={{categoryVariables @category}}
    aria-hidden="true"
    ...attributes
  >
    {{#if (eq @category.style_type "icon")}}
      {{icon @category.icon}}
    {{else if (eq @category.style_type "emoji")}}
      {{replaceEmoji (concat ":" @category.emoji ":")}}
    {{/if}}
  </span>
</template>;

export default CategoryIcon;
