import Component from "@glimmer/component";
import { optionalRequire } from "discourse/lib/utilities";
import CategoryIcon from "../../category-icon";

const CATEGORY_SQUARE = {
  color: "0088cc",
  style_type: "square",
};

const CATEGORY_ICON = {
  color: "e95829",
  style_type: "icon",
  icon: "bell",
};

const CATEGORY_EMOJI = {
  style_type: "emoji",
  emoji: "wave",
};

export default class StyleguideCategoryIcon extends Component {
  get styleGuideExample() {
    return optionalRequire(
      "discourse/plugins/styleguide/discourse/components/styleguide-example"
    );
  }

  get styleGuideComponent() {
    return optionalRequire(
      "discourse/plugins/styleguide/discourse/components/styleguide/component"
    );
  }

  get code() {
    return `
import CategoryIcon from "discourse/plugins/zlb-community/discourse/components/category-icon";

<CategoryIcon @category={{this.category}} />
`;
  }

  <template>
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<CategoryIcon>" @code={{this.code}}>
        <this.styleGuideComponent @tag="Square">
          <CategoryIcon @category={{CATEGORY_SQUARE}} />
        </this.styleGuideComponent>
        <this.styleGuideComponent @tag="Icon">
          <CategoryIcon @category={{CATEGORY_ICON}} />
        </this.styleGuideComponent>
        <this.styleGuideComponent @tag="Emoji">
          <CategoryIcon @category={{CATEGORY_EMOJI}} />
        </this.styleGuideComponent>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
