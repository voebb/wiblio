import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import PreloadStore from "discourse/lib/preload-store";
import DiscourseRoute from "discourse/routes/discourse";

export default class ZlbCommunityLobbyRoute extends DiscourseRoute {
  @service chatChannelsManager;
  @service appEvents;

  activate() {
    this.appEvents.trigger("chat:toggle-close");
  }

  async model({ category_id, event_id }) {
    const preloaded = PreloadStore.get("zlb-community-lobby");
    const data =
      preloaded ??
      (await ajax(`/zlb-community/c/${category_id}/event/${event_id}/lobby`));

    return {
      ...data,
      channel: this.chatChannelsManager.store(data.channel),
    };
  }
}
