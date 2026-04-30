import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import { eq } from "discourse/truth-helpers";
import Expander from "../../expander";

export default class StyleguidExpander extends Component {
  @tracked title = "Categories";
  @tracked content = "Arbitrary content here";
  @tracked open = true;
  @tracked hideTitle = false;
  @tracked userList = "false";
  @tracked extra = "";

  toggleOpen = () => {
    this.open = !this.open;
  };

  toggleHideTitle = () => {
    this.hideTitle = !this.hideTitle;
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

  get toggle() {
    return optionalRequire(
      "discourse/plugins/styleguide/discourse/components/styleguide/controls/toggle"
    );
  }

  get code() {
    return `
import Expander from "discourse/plugins/zlb-community/discourse/components/expander";

<Expander @title="${this.title}" @open="${this.open}" @hideTitle="${this.hideTitle}" @userList="${this.userList === "true"}">
  <:extra>${this.extra}</:extra>
  <:content>Some content</:content>
</Expander>
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<Expander>" @code={{this.code}}>
        <this.styleGuideComponent>
          <Expander
            @title={{this.title}}
            open={{this.open}}
            @hideTitle={{this.hideTitle}}
            @userList={{eq this.userList "true"}}
          >
            <:extra>{{this.extra}}</:extra>
            <:content>{{this.content}}</:content>
          </Expander>
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="@title">
            <input
              type="text"
              value={{this.title}}
              {{on "input" (withEventValue (fn (mut this.title)))}}
            />
          </this.row>
          <this.row @name="@hideTitle">
            <this.toggle
              @enabled={{this.hideTitle}}
              @action={{this.toggleHideTitle}}
            />
          </this.row>
          <this.row @name="@content">
            <input
              type="text"
              value={{this.content}}
              {{on "input" (withEventValue (fn (mut this.content)))}}
            />
          </this.row>
          <this.row @name="@extra">
            <input
              type="text"
              value={{this.extra}}
              {{on "input" (withEventValue (fn (mut this.extra)))}}
            />
          </this.row>
          <this.row @name="@open">
            <this.toggle @enabled={{this.open}} @action={{this.toggleOpen}} />
          </this.row>
          <this.row @name="@userList">
            <select {{on "input" (withEventValue (fn (mut this.userList)))}}>
              <option
                value="false"
                selected={{eq this.userList "false"}}
              >false</option>
              <option
                value="true"
                selected={{eq this.userList "true"}}
              >true</option>
            </select>
          </this.row>
        </this.controls>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
