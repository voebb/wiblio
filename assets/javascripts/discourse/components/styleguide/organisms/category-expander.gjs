import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import CategoryExpander from "../../category-expander";

export default class StyleguideCategoryExpander extends Component {
  @tracked count = 6;

  allSubcategories = [
    {
      id: 1,
      name: "Category with icon",
      url: "/category/1",
      description_text: "Description 1",
      style_type: "icon",
      icon: "far-circle",
    },
    {
      id: 2,
      name: "Category with emoji",
      url: "/category/2",
      description_text: "Description 2",
      style_type: "emoji",
      emoji: "wave",
    },
    {
      id: 3,
      name: "Category with square",
      url: "/category/3",
      description_text: "Description 3",
      style_type: "square",
      color: "0088cc",
    },
    {
      id: 4,
      name: "Category with long description",
      url: "/category/4",
      description_text:
        "Description 4 Description 4 Description 4 Description 4 Description 4 Description 4 Description 4 Description 4 Description 4",
    },
    {
      id: 5,
      name: "Category with medium description",
      url: "/category/5",
      description_text:
        "Description 5 is of medium length. It is not too long and not too short.",
    },
    {
      id: 6,
      name: "Category without description",
      url: "/category/6",
      description_text: "",
    },
    {
      id: 7,
      name: "Category 7",
      url: "/category/7",
      description_text: "Description 7",
    },
    {
      id: 8,
      name: "Category 8",
      url: "/category/8",
      description_text: "Description 8",
    },
  ];

  updateCount = (value) => {
    this.count = Math.max(0, Math.min(8, parseInt(value, 10) || 0));
  };

  get subcategories() {
    return this.allSubcategories.slice(0, this.count);
  }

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

  get controls() {
    return optionalRequire(
      "discourse/plugins/styleguide/discourse/components/styleguide/controls"
    );
  }

  get row() {
    return optionalRequire(
      "discourse/plugins/styleguide/discourse/components/styleguide/controls/row"
    );
  }

  get toggle() {
    return optionalRequire(
      "discourse/plugins/styleguide/discourse/components/styleguide/controls/toggle"
    );
  }

  get code() {
    return `
import CategoryExpander from "discourse/plugins/zlb-community/discourse/components/category-expander";

<CategoryExpander @subcategories="${this.subcategories}" />
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<CategoryExpander>" @code={{this.code}}>
        <this.styleGuideComponent>
          <CategoryExpander @subcategories={{this.subcategories}} />
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="@subcategories count">
            <input
              type="range"
              value={{this.count}}
              {{on "input" (withEventValue this.updateCount)}}
              min="0"
              max={{this.allSubcategories.length}}
              step="1"
            />
            {{this.count}}
            subcategories
          </this.row>
        </this.controls>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
