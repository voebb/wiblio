import Component from "@glimmer/component";
import bodyClass from "discourse/helpers/body-class";
import hideApplicationFooter from "discourse/helpers/hide-application-footer";
import hideApplicationSidebar from "discourse/helpers/hide-application-sidebar";
import { optionalRequire } from "discourse/lib/utilities";
import ChatChannel from "discourse/plugins/chat/discourse/components/chat-channel" with {
  discourseImport: "optional",
};
import LobbyHeader from "../components/lobby-header";

export default class ZlbCommunityLobby extends Component {
  get channel() {
    // Older Chat builds expose the whole route. Static builds export the channel itself.
    return (
      optionalRequire(
        "discourse/plugins/chat/discourse/components/chat/routes/channel"
      ) || ChatChannel
    );
  }

  <template>
    {{bodyClass "w-community-lobby"}}
    {{hideApplicationSidebar}}
    {{hideApplicationFooter}}
    <LobbyHeader
      @title={{@model.community.name}}
      @channel={{@model.channel}}
      @topic={{@model.topic}}
      class="w-community-lobby__header"
    />
    <div class="w-community-lobby__chat">
      {{#if this.channel}}
        <this.channel
          @channel={{@model.channel}}
          @targetMessageId={{@controller.targetMessageId}}
        />
      {{/if}}
    </div>
  </template>
}
