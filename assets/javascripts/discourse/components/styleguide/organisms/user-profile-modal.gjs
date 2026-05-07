import Component from "@glimmer/component";
import { action } from "@ember/object";
import { optionalRequire } from "discourse/lib/utilities";
import UserProfileModal from "../../modal/user-profile-modal";

export default class StyleguideUserProfileModal extends Component {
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
import UserProfileModal from "discourse/plugins/zlb-community/discourse/components/modal/user-profile-modal";

<UserProfileModal @inline={{true}} @closeModal={{this.closeModal}} />
`;
  }

  @action
  closeModal() {}

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<UserProfileModal>" @code={{this.code}}>
        <this.styleGuideComponent>
          <UserProfileModal @inline={{true}} @closeModal={{this.closeModal}} />
        </this.styleGuideComponent>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
