import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import DashboardHeader from "../../dashboard-header";

export default class StyleguideDashboardHeader extends Component {
  @tracked name = "The Drummers";
  @tracked description = "Your community: KitKat Group";
  @tracked backgroundImageUrl = "/images/bubbles-bg.png";
  @tracked backgroundImageDarkUrl = "/images/firenoise.png";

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
      import DashboardHeader from "discourse/plugins/zlb-community/discourse/components/dashboard-header";

      <DashboardHeader @model="${this.model}" />
    `;
  }

  get model() {
    return {
      community: {
        name: this.name,
        description: this.description,
        background_image_url: this.backgroundImageUrl,
        background_image_dark_url: this.backgroundImageDarkUrl,
      },
    };
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<DashboardHeader>" @code={{this.code}}>
        <this.styleGuideComponent>
          <DashboardHeader @model={{this.model}} />
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="@name">
            <input
              type="text"
              value={{this.name}}
              {{on "input" (withEventValue (fn (mut this.name)))}}
            />
          </this.row>
          <this.row @name="@description">
            <input
              type="text"
              value={{this.description}}
              {{on "input" (withEventValue (fn (mut this.description)))}}
            />
          </this.row>
          <this.row @name="@backgroundImageUrl">
            <input
              type="text"
              value={{this.backgroundImageUrl}}
              {{on "input" (withEventValue (fn (mut this.backgroundImageUrl)))}}
            />
          </this.row>
          <this.row @name="@backgroundImageDarkUrl">
            <input
              type="text"
              value={{this.backgroundImageDarkUrl}}
              {{on
                "input"
                (withEventValue (fn (mut this.backgroundImageDarkUrl)))
              }}
            />
          </this.row>
        </this.controls>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
