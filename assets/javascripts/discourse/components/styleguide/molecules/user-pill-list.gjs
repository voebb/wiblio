import Component from "@glimmer/component";
import { optionalRequire } from "discourse/lib/utilities";
import UserPillList from "../../user-pill-list";

export default class StyleguideUserPillList extends Component {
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
import UserPillList from "discourse/plugins/zlb-community/discourse/components/user-pill-list";

<UserPillList @users={{this.users}} />
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<UserPillList>" @code={{this.code}}>
        <this.styleGuideComponent>
          <UserPillList @users={{this.users}} />
        </this.styleGuideComponent>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
