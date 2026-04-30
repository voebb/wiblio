import Component from "@glimmer/component";
import { optionalRequire } from "discourse/lib/utilities";
import LobbyUserList from "../../lobby-user-list";

export default class StyleguideLobbyUserList extends Component {
  users = [
    {
      username: "janedoe",
      name: "Jane Doe",
      avatar_template: "/letter_avatar_proxy/v4/letter/j/67b0d6/{size}.png",
    },
    {
      username: "johndoe",
      name: "John Doe",
      avatar_template: "/letter_avatar_proxy/v4/letter/j/aaaaaa/{size}.png",
    },
    {
      username: "alexsmith",
      name: "Alex Smith",
      avatar_template: "/letter_avatar_proxy/v4/letter/a/9de0a6/{size}.png",
    },
  ];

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
import LobbyUserList from "discourse/plugins/zlb-community/discourse/components/lobby-user-list";

<LobbyUserList @users={{this.users}} />
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<LobbyUserList>" @code={{this.code}}>
        <this.styleGuideComponent>
          <LobbyUserList @users={{this.users}} />
        </this.styleGuideComponent>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
