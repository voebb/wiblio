import Component from "@glimmer/component";
import DButton from "discourse/components/d-button";
import UserLink from "discourse/components/user-link";
import avatar from "discourse/helpers/avatar";
import icon from "discourse/helpers/d-icon";
import formatUsername from "discourse/helpers/format-username";

export default class UserPill extends Component {
  get wrapperElement() {
    return this.args.action ? DButton : UserLink;
  }

  <template>
    <this.wrapperElement
      @user={{@user}}
      @action={{@action}}
      class="zlb-community-user-pill"
      ...attributes
    >
      {{avatar @user imageSize="medium" hideTitle=true}}
      <div class="zlb-community-user-pill__details">
        <span class="zlb-community-user-pill__username">
          {{formatUsername @user.username}}
        </span>
        {{#if @user.name}}
          <span class="zlb-community-user-pill__name">
            {{@user.name}}
          </span>
        {{/if}}
      </div>
      {{#if @action}}
        {{icon "pen"}}
      {{/if}}
    </this.wrapperElement>
  </template>
}
