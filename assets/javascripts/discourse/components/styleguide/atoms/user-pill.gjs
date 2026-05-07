import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import UserPill from "../../user-pill";

export default class StyleguideUserPill extends Component {
  @tracked
  user = {
    username: "janedoe",
    name: "Jane Doe",
    title: "Community Leader",
    avatar_template: "/letter_avatar_proxy/v4/letter/j/67b0d6/small.png",
  };

  @action
  noop() {}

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
import UserPill from "discourse/plugins/zlb-community/discourse/components/user-pill";

<UserPill @user="${this.user}" />
<UserPill @user="${this.user}" @action={{noop()}} />
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<UserPill>" @code={{this.code}}>
        <this.styleGuideComponent @tag="as user link">
          <UserPill @user={{this.user}} />
        </this.styleGuideComponent>
        <this.styleGuideComponent @tag="as button">
          <UserPill @user={{this.user}} @action={{this.noop}} />
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="@user.username">
            <input
              type="text"
              value={{this.user.username}}
              {{on "input" (withEventValue (fn (mut this.user.username)))}}
            />
          </this.row>
          <this.row @name="@user.name">
            <input
              type="text"
              value={{this.user.name}}
              {{on "input" (withEventValue (fn (mut this.user.name)))}}
            />
          </this.row>
          <this.row @name="@user.title">
            <input
              type="text"
              value={{this.user.title}}
              {{on "input" (withEventValue (fn (mut this.user.title)))}}
            />
          </this.row>
        </this.controls>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
