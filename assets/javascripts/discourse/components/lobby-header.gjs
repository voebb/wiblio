import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import didUpdate from "@ember/render-modifiers/modifiers/did-update";
import willDestroy from "@ember/render-modifiers/modifiers/will-destroy";
import { service } from "@ember/service";
import DButton from "discourse/components/d-button";
import { i18n } from "discourse-i18n";
import LobbyUserList from "./lobby-user-list";
import LeaveLobbyModal from "./modal/leave-lobby-modal";
import UserProfileModal from "./modal/user-profile-modal";

export default class LobbyHeader extends Component {
  @service modal;
  @service chatApi;
  @service currentUser;
  @service presence;
  @service appEvents;

  @tracked members = [];
  @tracked onlineUsers = [];

  onPresenceChange = (channel) => {
    this.onlineUsers = [...(channel.get("users") ?? [])];
    this.refreshMembers();
  };

  #presenceChannel = null;

  constructor(owner, args) {
    super(owner, args);
    this.appEvents.on(
      "zlb-community:profile-updated",
      this,
      this.refreshMembers
    );
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.appEvents.off(
      "zlb-community:profile-updated",
      this,
      this.refreshMembers
    );
  }

  get #componentDestroyed() {
    return this.isDestroying || this.isDestroyed;
  }

  get membershipFollowing() {
    return this.args.channel?.currentUserMembership?.following;
  }

  get channelMembershipsCount() {
    return this.args.channel?.membershipsCount;
  }

  get onlineMembers() {
    return (
      // NOTE: This allows us to do static rendering for the styleguide.
      this.args.users ??
      this.members
        .filter((membership) =>
          this.onlineUsers.some(({ id }) => id === membership.user.id)
        )
        .map(({ user }) => user)
    );
  }

  @action
  async setup() {
    // NOTE: This allows us to do static rendering for the styleguide.
    if (this.args.users) {
      return;
    }

    this.#presenceChannel = this.presence.getChannel("/chat/online");
    const memberships = this.chatApi.listChannelMemberships(
      this.args.channel.id
    );

    this.#presenceChannel.enter();
    await Promise.all([this.#presenceChannel.subscribe(), memberships.load()]);
    if (this.#componentDestroyed) {
      return;
    }

    this.#presenceChannel.on("change", this.onPresenceChange);
    this.onlineUsers = [...(this.#presenceChannel.get("users") ?? [])];
    this.members = memberships.items;
  }

  @action
  async refreshMembers() {
    if (this.args.users) {
      return;
    }

    const memberships = this.chatApi.listChannelMemberships(
      this.args.channel.id
    );
    await memberships.load();
    if (this.#componentDestroyed) {
      return;
    }

    // We want the current user first
    const sortedMemberships = [
      ...memberships.items.filter((m) => m.user.id === this.currentUser.id),
      ...memberships.items.filter((m) => m.user.id !== this.currentUser.id),
    ];
    this.members = sortedMemberships;
  }

  @action
  async teardown() {
    this.#presenceChannel?.off("change", this.onPresenceChange);
    await this.#presenceChannel?.leave();
    await this.#presenceChannel?.unsubscribe();
  }

  @action
  leaveLobby() {
    this.modal.show(LeaveLobbyModal, { model: { topic: this.args.topic } });
  }

  @action
  openUserProfileModal() {
    this.modal.show(UserProfileModal);
  }

  <template>
    <header
      class="w-community-lobby-header"
      {{didInsert this.setup}}
      {{willDestroy this.teardown}}
      {{didUpdate
        this.refreshMembers
        this.membershipFollowing
        this.channelMembershipsCount
      }}
      ...attributes
    >
      <h1 class="w-community-lobby-header__title">
        {{i18n "zlb_community.lobby_header.title"}}
      </h1>
      {{#if @title}}
        <h2
          class="w-community-highlighted-title w-community-lobby-header__subtitle qa-lobby-header-subtitle"
        >{{@title}}</h2>
      {{/if}}
      <DButton
        @action={{this.leaveLobby}}
        @icon="xmark"
        @ariaLabel="zlb_community.chat.leave.title"
        @title="zlb_community.chat.leave.title"
        class="btn-icon btn-transparent no-text btn-large qa-lobby-back-to-event w-community-lobby-header__button"
      />
      <LobbyUserList
        @users={{this.onlineMembers}}
        @user={{this.currentUser}}
        @action={{this.openUserProfileModal}}
      />
    </header>
  </template>
}
