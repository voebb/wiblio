import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import CategoryIcon from "../../category-icon";
import Header from "../../header";

export default class StyleguideHeader extends Component {
  @tracked title = "You are in!";
  @tracked subtitle = "Your community: KitKat Group";
  CATEGORY = {
    style_type: "emoji",
    emoji: "wave",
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
import Header from "discourse/plugins/zlb-community/discourse/components/header";

<Header @title="${this.title}" @subtitle="${this.subtitle}" />
`;
  }

  get codeWithTitleBlock() {
    return `
import Header from "discourse/plugins/zlb-community/discourse/components/header";

<Header>
  <:title>
    <CategoryIcon @category={{this.CATEGORY}} /> {{this.title}}
  </:title>
</Header>
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}

    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<Header>" @code={{this.code}}>
        <this.styleGuideComponent>
          <Header @title={{this.title}} @subtitle={{this.subtitle}} />
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="@title">
            <input
              type="text"
              value={{this.title}}
              {{on "input" (withEventValue (fn (mut this.title)))}}
            />
          </this.row>
          <this.row @name="@subtitle">
            <input
              type="text"
              value={{this.subtitle}}
              {{on "input" (withEventValue (fn (mut this.subtitle)))}}
            />
          </this.row>
        </this.controls>
      </this.styleGuideExample>

      <this.styleGuideExample
        @title="<Header> with title block"
        @code={{this.codeWithTitleBlock}}
      >
        <this.styleGuideComponent>
          <Header>
            <:title>
              <CategoryIcon @category={{this.CATEGORY}} />
              {{this.title}}
            </:title>
          </Header>
        </this.styleGuideComponent>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
