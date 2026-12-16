import bodyClass from "discourse/helpers/body-class";
import hideApplicationFooter from "discourse/helpers/hide-application-footer";
import hideApplicationSidebar from "discourse/helpers/hide-application-sidebar";
import ChatChannel from "discourse/plugins/chat/discourse/components/chat-channel" with {
  discourseImport: "optional",
};
import LobbyHeader from "../components/lobby-header";

export default <template>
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
    {{#if ChatChannel}}
      <ChatChannel
        @channel={{@model.channel}}
        @targetMessageId={{@controller.targetMessageId}}
      />
    {{/if}}
  </div>
</template>
