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

  manyUsers = [
    {
      username: "jo",
      name: "Jo",
      avatar_template: "/letter_avatar_proxy/v4/letter/j/67b0d6/small.png",
    },
    {
      username: "alexandriavoronova",
      name: "Alexandria Voronova",
      avatar_template: "/letter_avatar_proxy/v4/letter/a/e47c05/small.png",
    },
    {
      username: "max",
      name: "Max",
      avatar_template: "/letter_avatar_proxy/v4/letter/m/aaaaaa/small.png",
    },
    {
      username: "bartholomewjenkinsiii",
      name: "Bartholomew Jenkins III",
      avatar_template: "/letter_avatar_proxy/v4/letter/b/3ab5a2/small.png",
    },
    {
      username: "li",
      name: "Li",
      avatar_template: "/letter_avatar_proxy/v4/letter/l/9de0a6/small.png",
    },
    {
      username: "marisoldelacruzherrera",
      name: "Marisol de la Cruz Herrera",
      avatar_template: "/letter_avatar_proxy/v4/letter/m/c5692b/small.png",
    },
    {
      username: "tomk",
      name: "Tom K.",
      avatar_template: "/letter_avatar_proxy/v4/letter/t/67b0d6/small.png",
    },
    {
      username: "christopherwilliamson",
      name: "Christopher Williamson",
      avatar_template: "/letter_avatar_proxy/v4/letter/c/aaaaaa/small.png",
    },
    {
      username: "nia",
      name: "Nia",
      avatar_template: "/letter_avatar_proxy/v4/letter/n/e47c05/small.png",
    },
    {
      username: "konstantinospapadopoulos",
      name: "Konstantinos Papadopoulos",
      avatar_template: "/letter_avatar_proxy/v4/letter/k/3ab5a2/small.png",
    },
    {
      username: "sue",
      name: "Sue",
      avatar_template: "/letter_avatar_proxy/v4/letter/s/c5692b/small.png",
    },
    {
      username: "elizabethannmontgomery",
      name: "Elizabeth Ann Montgomery",
      avatar_template: "/letter_avatar_proxy/v4/letter/e/9de0a6/small.png",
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

  get codeManyUsers() {
    return `
import LobbyUserList from "discourse/plugins/zlb-community/discourse/components/lobby-user-list";

<LobbyUserList @users={{this.manyUsers}} />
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
      <this.styleGuideExample
        @title="<LobbyUserList> (12 users)"
        @code={{this.codeManyUsers}}
      >
        <this.styleGuideComponent>
          <LobbyUserList @users={{this.manyUsers}} />
        </this.styleGuideComponent>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
