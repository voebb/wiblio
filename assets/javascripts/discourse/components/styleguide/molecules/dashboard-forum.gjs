import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import DashboardForum from "../../dashboard-forum";

export default class StyleguideDashboardForum extends Component {
  @tracked count = 9;

  allSubcategories = [
    {
      id: 1,
      name: "Category with icon",
      style_type: "icon",
      slug: "slug1",
      icon: "far-circle",
    },
    {
      id: 2,
      name: "Category with emoji",
      slug: "slug2",
      style_type: "emoji",
      emoji: "wave",
    },
    {
      id: 3,
      name: "Category with square",
      slug: "slug3",
      style_type: "square",
      color: "0088cc",
    },
    {
      id: 4,
      name: "Category with icon",
      style_type: "icon",
      slug: "slug4",
      icon: "pen",
    },
    {
      id: 5,
      name: "Category with emoji",
      slug: "slug5",
      style_type: "emoji",
      emoji: "coconut",
    },
    {
      id: 6,
      name: "Category with square",
      slug: "slug6",
      style_type: "square",
      color: "ffc914",
    },
    {
      id: 7,
      name: "Category with square",
      slug: "slug7",
      style_type: "square",
      color: "fa6c8d",
    },
    {
      id: 8,
      name: "Category with emoji",
      slug: "slug8",
      style_type: "emoji",
      emoji: "ice_cream",
    },
    {
      id: 9,
      name: "Category with square",
      slug: "slug9",
      style_type: "square",
      color: "e45735",
    },
  ];

  updateCount = (value) => {
    this.count = Math.max(0, Math.min(9, parseInt(value, 10) || 0));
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

  get code() {
    return `
      import DashboardForum from "discourse/plugins/zlb-community/discourse/components/dashboard-forum";

      <DashboardForum @model="${this.model}" />
    `;
  }

  get model() {
    return {
      subcategories: this.subcategories,
      parent_category: {
        id: "1",
        slug: "parent-slug",
      },
    };
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<DashboardForum>" @code={{this.code}}>
        <this.styleGuideComponent>
          <DashboardForum @model={{this.model}} />
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="@subcategories count">
            <input
              type="range"
              value={{this.count}}
              {{on "input" (withEventValue this.updateCount)}}
              min="0"
              max="9"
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
