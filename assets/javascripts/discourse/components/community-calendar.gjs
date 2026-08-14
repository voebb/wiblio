import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import moment from "moment";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { bind } from "discourse/lib/decorators";
import Category from "discourse/models/category";
import { i18n } from "discourse-i18n";
import { optionalRequireEventsModule } from "../lib/events-plugin";

export default class CommunityCalendar extends Component {
  @service composer;
  @service currentUser;
  @service siteSettings;
  @service discoursePostEventService;

  get formatEventForCalendar() {
    return optionalRequireEventsModule(
      "discourse/lib/format-event-for-calendar"
    );
  }

  get FullCalendar() {
    return optionalRequireEventsModule("discourse/components/full-calendar");
  }

  get openEventComposer() {
    return optionalRequireEventsModule("discourse/lib/open-event-composer");
  }

  get canCreateEvent() {
    if (!this.currentUser) {
      return false;
    }

    return (
      this.currentUser.can_create_discourse_post_event &&
      this.currentUser.can_create_topic
    );
  }

  get category() {
    return this.args.categoryId
      ? Category.findById(this.args.categoryId)
      : null;
  }

  get customButtons() {
    return {
      createEvent: {
        text: i18n("zlb_community.community_calendar.create_event"),
        click: () => this.onCreateEventClick(),
      },
    };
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

  @action
  async onDateClick(info) {
    await this.openEventComposer({
      composer: this.composer,
      currentUser: this.currentUser,
      siteSettings: this.siteSettings,
      info,
      category: this.category,
    });
  }

  @action
  onCreateEventClick() {
    this.onDateClick({ startStr: moment().format(), allDay: true });
  }

  <template>
    <this.FullCalendar
      @onLoadEvents={{this.loadEvents}}
      @onDateClick={{if this.canCreateEvent this.onDateClick}}
      @customButtons={{if this.canCreateEvent this.customButtons}}
      @rightHeaderToolbar={{if
        this.canCreateEvent
        "createEvent timeGridDay,timeGridWeek,dayGridMonth,listYear"
        "timeGridDay,timeGridWeek,dayGridMonth,listYear"
      }}
      @height="650px"
      @initialView="dayGridMonth"
      @refreshKey={{@categoryId}}
    />
  </template>
}
