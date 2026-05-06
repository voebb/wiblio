import Component from "@glimmer/component";
import bodyClass from "discourse/helpers/body-class";
import hideApplicationFooter from "discourse/helpers/hide-application-footer";
import hideApplicationSidebar from "discourse/helpers/hide-application-sidebar";
import { optionalRequire } from "discourse/lib/utilities";
import LobbyHeader from "../components/lobby-header";

export default class ZlbCommunityLobby extends Component {
  get channel() {
    return optionalRequire(
      "discourse/plugins/chat/discourse/components/chat/routes/channel"
    );
  }

  <template>
    {{bodyClass "zlb-community-lobby"}}
    {{hideApplicationSidebar}}
    {{hideApplicationFooter}}
    <LobbyHeader
      @title={{@model.community.name}}
      @channel={{@model.channel}}
      @topic={{@model.topic}}
      class="zlb-community-lobby__header"
    />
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
