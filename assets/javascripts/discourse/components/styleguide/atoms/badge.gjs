import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import Badge from "../../badge";

export default class StyleguideBadge extends Component {
  @tracked content = "7";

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
import Badge from "discourse/plugins/zlb-community/discourse/components/badge";

<Badge>
  <:content>${this.content}</:content>
</Badge>
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<Badge>" @code={{this.code}}>
        <this.styleGuideComponent>
          <Badge>
            <:content>{{this.content}}</:content>
          </Badge>
        </this.styleGuideComponent>

        <this.controls>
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
