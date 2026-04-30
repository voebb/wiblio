import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DButton from "discourse/components/d-button";
import { i18n } from "discourse-i18n";
import LobbyUserList from "./lobby-user-list";
import LeaveLobby from "./modal/leave-lobby";

export default class LobbyHeader extends Component {
  @service modal;

  @action
  leaveLobby() {
    this.modal.show(LeaveLobby, { model: { topic: this.args.topic } });
  }

  <template>
    <header class="zlb-community-lobby-header" ...attributes>
      <h1 class="zlb-community-lobby-header__title">
        {{i18n "zlb_community.lobby_header.title"}}
      </h1>
      {{#if @title}}
        <h2
          class="zlb-highlighted-title zlb-community-lobby-header__subtitle qa-lobby-header-subtitle"
        >{{@title}}</h2>
      {{/if}}
      <DButton
        @action={{this.leaveLobby}}
        @icon="ellipsis-vertical"
        @translatedAriaLabel="Exit lobby"
        class="btn-icon no-text qa-lobby-back-to-event zlb-community-lobby-header__button"
      />
      <LobbyUserList @users={{@users}} />
    </header>
  </template>
}
