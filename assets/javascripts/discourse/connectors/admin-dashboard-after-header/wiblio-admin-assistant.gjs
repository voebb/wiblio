import Component from "@glimmer/component";
import { service } from "@ember/service";
import getURL from "discourse/lib/get-url";
import { i18n } from "discourse-i18n";

export default class WiblioAdminAssistant extends Component {
  @service currentUser;

  get assistantUrl() {
    const username = this.currentUser?.wiblio_admin_assistant_username;
    if (!this.currentUser?.admin || !username) {
      return;
    }

    const query = new URLSearchParams({
      username,
      title: i18n("admin.wiblio_admin_assistant.title"),
    });
    return getURL(`/new-message?${query}`);
  }

  <template>
    {{#if this.assistantUrl}}
      <a
        class="btn btn-default"
        href={{this.assistantUrl}}
        target="_blank"
        rel="noopener noreferrer"
      >
        {{i18n "admin.wiblio_admin_assistant.title"}}
      </a>
    {{/if}}
  </template>
}
