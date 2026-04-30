import Component from "@glimmer/component";
import { trustHTML } from "@ember/template";
import DButton from "discourse/components/d-button";
import { i18n } from "discourse-i18n";

export default class ZlbCommunityLobbyJoin extends Component {
  static shouldRender(args, context, owner) {
    return (
      owner.lookup("service:router").currentRouteName === "zlbCommunityLobby"
    );
  }

  <template>
    <div class="zlb-community-lobby-join qa-lobby-join">
      <h2 class="zlb-community-lobby-join__title qa-lobby-join-title">
        {{i18n "zlb_community.chat.join.title"}}
      </h2>
      <p>
        {{i18n "zlb_community.chat.join.description"}}
      </p>
      <p>
        {{trustHTML (i18n "zlb_community.chat.join.message")}}
      </p>
      <DButton
        @icon="arrow-right"
        @action={{@outletArgs.onJoinChannel}}
        @translatedLabel={{i18n "zlb_community.chat.join.enter"}}
        @disabled={{@outletArgs.disabled}}
        class="btn-primary btn-large zlb-community-lobby-join__button qa-lobby-join-enter"
      />
    </div>
  </template>
}
