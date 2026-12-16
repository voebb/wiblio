import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { popupAjaxError } from "discourse/lib/ajax-error";
import getURL from "discourse/lib/get-url";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import communityRequest from "../lib/community-request.js";

export default class CommunityInbox extends Component {
  @service currentUser;

  @tracked busy = false;

  get inbox() {
    return this.currentUser?.community_inbox;
  }

  @action
  async answer(id, answer) {
    this.busy = true;
    try {
      await communityRequest("invitations/" + id, { answer });
      if (answer === "accept") {
        window.location.assign(getURL("/zlb-community/c/" + id + "/dashboard"));
      } else {
        window.location.reload();
      }
    } catch (error) {
      popupAjaxError(error);
      this.busy = false;
    }
  }

  <template>
    {{#each this.inbox.invitations as |invitation|}}
      <div class="w-inbox alert alert-info">
        <span>{{i18n "zlb_manage.invited" community=invitation.name}}</span>
        <DButton
          class="btn-primary"
          @action={{fn this.answer invitation.id "accept"}}
          @disabled={{this.busy}}
          @label="zlb_manage.accept"
        />
        <DButton
          class="btn-flat"
          @action={{fn this.answer invitation.id "decline"}}
          @disabled={{this.busy}}
          @label="zlb_manage.decline"
        />
      </div>
    {{/each}}
    {{#if this.inbox.removed}}
      <div class="w-inbox alert alert-info">
        <span>{{i18n "zlb_manage.fallback"}}</span>
        <a href={{getURL "/latest"}}>{{i18n "zlb_manage.latest"}}</a>
        <DButton
          class="btn-flat"
          @action={{fn this.answer 0 "dismiss"}}
          @disabled={{this.busy}}
          @label="zlb_manage.dismiss"
        />
      </div>
    {{/if}}
  </template>
}
