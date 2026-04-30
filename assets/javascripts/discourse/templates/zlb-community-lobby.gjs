import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DButton from "discourse/components/d-button";
import bodyClass from "discourse/helpers/body-class";
import hideApplicationFooter from "discourse/helpers/hide-application-footer";
import hideApplicationSidebar from "discourse/helpers/hide-application-sidebar";
import { optionalRequire } from "discourse/lib/utilities";
import Header from "../components/header";
import LeaveLobby from "../components/modal/leave-lobby";

export default class ZlbCommunityLobby extends Component {
  @service modal;

  @action
  leaveLobby() {
    this.modal.show(LeaveLobby, { model: { topic: this.args.model.topic } });
  }

  get channel() {
    return optionalRequire(
      "discourse/plugins/chat/discourse/components/chat/routes/channel"
    );
  }

  <template>
    {{bodyClass "zlb-community-lobby"}}
    {{hideApplicationSidebar}}
    {{hideApplicationFooter}}
    <div class="zlb-community-lobby__header">
      <Header @title={{@model.community.name}} />
      <DButton
        @action={{this.leaveLobby}}
        @icon="ellipsis-vertical"
        class="btn-icon no-text qa-lobby-back-to-event"
      />
    </div>
    <div class="zlb-community-lobby__chat">
      {{#if this.channel}}
        <this.channel
          @channel={{@model.channel}}
          @targetMessageId={{@controller.targetMessageId}}
        />
      {{/if}}
    </div>
  </template>
}
