import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { bind } from "discourse/lib/decorators";
import { optionalRequire } from "discourse/lib/utilities";

export default class CommunityCalendar extends Component {
  @service siteSettings;
  @service discoursePostEventService;

  get formatEventForCalendar() {
    return optionalRequire(
      "discourse/plugins/discourse-calendar/discourse/lib/format-event-for-calendar"
    );
  }

  get FullCalendar() {
    return optionalRequire(
      "discourse/plugins/discourse-calendar/discourse/components/full-calendar"
    );
  }

  @bind
  async loadEvents(info) {
    try {
      const events = await this.discoursePostEventService.fetchEvents({
        after: info.startStr,
        before: info.endStr,
        include_ongoing: true,
        category_id: this.args.categoryId,
        include_subcategories: true,
      });
      return this.formattedEvents(events);
    } catch (error) {
      popupAjaxError(error);
    }
  }

  @action
  formattedEvents(events = []) {
    const timezone = this.currentUser?.user_option?.timezone;
    return events.map((event) =>
      this.formatEventForCalendar(
        event,
        this.siteSettings.map_events_to_color,
        timezone
      )
    );
  }

  <template>
    <this.FullCalendar
      @onLoadEvents={{this.loadEvents}}
      @height="650px"
      @initialView="dayGridMonth"
      @refreshKey={{@categoryId}}
    />
  </template>
}
