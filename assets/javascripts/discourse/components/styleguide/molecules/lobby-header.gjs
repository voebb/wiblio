import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import LobbyHeader from "../../lobby-header";

export default class StyleguideLobbyHeader extends Component {
  @tracked title = "Your community: KitKat Group";
  @tracked
  topic = {
    id: 1,
    title: "Quarterly planning session",
    slug: "quarterly-planning-session",
  };

  users = [
    {
      username: "janedoe",
      name: "Jane Doe",
      avatar_template: "/letter_avatar_proxy/v4/letter/j/67b0d6/small.png",
    },
    {
      username: "johndoe",
      name: "John Doe",
      avatar_template: "/letter_avatar_proxy/v4/letter/j/aaaaaa/small.png",
    },
    {
      username: "alexsmith",
      name: "Alex Smith",
      avatar_template: "/letter_avatar_proxy/v4/letter/a/9de0a6/small.png",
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
import LobbyHeader from "discourse/plugins/zlb-community/discourse/components/lobby-header";

<LobbyHeader @title="${this.title}" @topic={{this.topic}} @users={{this.users}} />
`;
  }

  get codeManyUsers() {
    return `
import LobbyHeader from "discourse/plugins/zlb-community/discourse/components/lobby-header";

<LobbyHeader @title="${this.title}" @topic={{this.topic}} @users={{this.manyUsers}} />
`;
  }

  get codeEmpty() {
    return `
import LobbyHeader from "discourse/plugins/zlb-community/discourse/components/lobby-header";

<LobbyHeader @title="${this.title}" @topic={{this.topic}} />
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<LobbyHeader>" @code={{this.code}}>
        <this.styleGuideComponent>
          <LobbyHeader
            @title={{this.title}}
            @topic={{this.topic}}
            @users={{this.users}}
          />
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="@title">
            <input
              type="text"
              value={{this.title}}
              {{on "input" (withEventValue (fn (mut this.title)))}}
            />
          </this.row>
          <this.row @name="@topic.slug">
            <input
              type="text"
              value={{this.topic.slug}}
              {{on "input" (withEventValue (fn (mut this.topic.slug)))}}
            />
          </this.row>
        </this.controls>
      </this.styleGuideExample>

      <this.styleGuideExample
        @title="<LobbyHeader> (12 users)"
        @code={{this.codeManyUsers}}
      >
        <this.styleGuideComponent>
          <LobbyHeader
            @title={{this.title}}
            @topic={{this.topic}}
            @users={{this.manyUsers}}
          />
        </this.styleGuideComponent>
      </this.styleGuideExample>

      <this.styleGuideExample
        @title="<LobbyHeader> (no users)"
        @code={{this.codeEmpty}}
      >
        <this.styleGuideComponent>
          <LobbyHeader @title={{this.title}} @topic={{this.topic}} />
        </this.styleGuideComponent>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
