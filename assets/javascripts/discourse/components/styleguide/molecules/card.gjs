import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import Card from "../../card";

export default class StyleguideCard extends Component {
  @tracked emoji = "🎉";
  @tracked title = "Veranstaltungen";
  @tracked content = "Main content";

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
import Card from "discourse/plugins/zlb-community/discourse/components/card";

<Card @emoji="${this.emoji}" @title="${this.title}">
  <:content>
    Main content
  </:content>
</Card>
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<Card>" @code={{this.code}}>
        <this.styleGuideComponent>
          <Card @emoji={{this.emoji}} @title={{this.title}}>
            <:content>
              {{this.content}}
            </:content>
          </Card>
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="@emoji">
            <input
              type="text"
              value={{this.emoji}}
              {{on "input" (withEventValue (fn (mut this.emoji)))}}
            />
          </this.row>
          <this.row @name="@title">
            <input
              type="text"
              value={{this.title}}
              {{on "input" (withEventValue (fn (mut this.title)))}}
            />
          </this.row>
          <this.row @name="content">
            <input
              type="text"
              value={{this.content}}
              {{on "input" (withEventValue (fn (mut this.content)))}}
            />
          </this.row>
        </this.controls>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
