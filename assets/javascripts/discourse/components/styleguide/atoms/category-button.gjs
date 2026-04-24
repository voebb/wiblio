import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import CategoryButton from "../../category-button";

export default class StyleguideCategoryButton extends Component {
  @tracked
  category = {
    style_type: "emoji",
    emoji: "snail",
    icon: "bell",
    name: "Schädlinge & Krankheiten",
    url: "#url",
    description_text: null,
    color: "f00",
    id: "loreum-ipsum",
  };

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
import CategoryButton from "discourse/plugins/zlb-community/discourse/components/CategoryButton";

<CategoryButton @category="${this.category}" />
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<CategoryButton>" @code={{this.code}}>
        <this.styleGuideComponent>
          <CategoryButton @category={{this.category}} />
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="@category.style_type">
            <select
              value={{this.category.emoji}}
              {{on
                "input"
                (withEventValue (fn (mut this.category.style_type)))
              }}
            >
              <option value="emoji" selected>Emoji</option>
              <option value="icon">Icon</option>
            </select>
          </this.row>
          <this.row @name="@category.emoji">
            <input
              type="text"
              value={{this.category.emoji}}
              {{on "input" (withEventValue (fn (mut this.category.emoji)))}}
            />
          </this.row>
          <this.row @name="@category.icon">
            <input
              type="text"
              value={{this.category.icon}}
              {{on "input" (withEventValue (fn (mut this.category.icon)))}}
            />
          </this.row>
          <this.row @name="@category.name">
            <input
              type="text"
              value={{this.category.name}}
              {{on "input" (withEventValue (fn (mut this.category.name)))}}
            />
          </this.row>
          <this.row @name="@category.url">
            <input
              type="text"
              value={{this.category.url}}
              {{on "input" (withEventValue (fn (mut this.category.url)))}}
            />
          </this.row>
          <this.row @name="@category.description_text">
            <input
              type="text"
              value={{this.category.description_text}}
              {{on
                "input"
                (withEventValue (fn (mut this.category.description_text)))
              }}
            />
          </this.row>
          <this.row @name="@category.id">
            <input
              type="text"
              value={{this.category.id}}
              {{on "input" (withEventValue (fn (mut this.category.id)))}}
            />
          </this.row>
        </this.controls>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
