import Component from "@glimmer/component";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import icon from "discourse/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default class ZlbCommunityCreateLink extends Component {
  @service currentUser;

  <template>
    {{#if this.currentUser.can_create_zlb_community}}
      <LinkTo
        @route="zlbCommunityNewCommunity"
        class="btn btn-flat zlb-community-create-link"
      >
        {{icon "plus"}}
        {{i18n "zlb_community.new_community.title"}}
      </LinkTo>
    {{/if}}
  </template>
}
