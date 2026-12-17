import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import { ADMIN_PANEL } from "discourse/lib/sidebar/panels";
import DButton from "discourse/ui-kit/d-button";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default class WiblioSidebarAction extends Component {
  @service appEvents;
  @service chat;
  @service currentUser;
  @service router;
  @service sidebarState;

  @tracked opening = false;

  get showAssistant() {
    return (
      this.sidebarState.currentPanelKey === ADMIN_PANEL &&
      this.currentUser?.admin &&
      this.currentUser.wiblio_admin_assistant_username &&
      this.chat.userCanChat &&
      this.chat.userCanDirectMessage
    );
  }

  @action
  async openAssistant() {
    if (this.opening) {
      return;
    }

    this.opening = true;
    try {
      const channel = await this.chat.upsertDmChannel({
        usernames: [this.currentUser.wiblio_admin_assistant_username],
      });

      if (channel) {
        // Open over the dashboard even when the user normally prefers full-page chat.
        this.appEvents.trigger(
          "chat:open-url",
          this.router.urlFor("chat.channel", ...channel.routeModels)
        );
      }
    } finally {
      this.opening = false;
    }
  }

  <template>
    {{#if this.showAssistant}}
      {{! Let the click bubble so the mobile navigation closes before the chat opens. }}
      <DButton
        class="btn-flat sidebar-section-link w-admin-assistant"
        @disabled={{this.opening}}
        @icon="far-discobot"
        @label="admin.wiblio_admin_assistant.title"
        {{on "click" this.openAssistant}}
      />
    {{else if this.currentUser.can_create_zlb_community}}
      <LinkTo
        class="btn btn-flat w-community-create-link"
        @route="zlbCommunityNewCommunity"
      >
        {{dIcon "plus"}}
        {{i18n "zlb_community.new_community.title"}}
      </LinkTo>
    {{/if}}
  </template>
}
