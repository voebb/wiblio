import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { service } from "@ember/service";
import moment from "moment";
import { or } from "discourse/truth-helpers";
import { i18n } from "discourse-i18n";
import { optionalRequireEventsModule } from "../lib/events-plugin";
import Card from "./card";

function formatDate(date) {
  return new Intl.DateTimeFormat(moment.locale(), {
    day: "2-digit",
    month: "2-digit",
  }).format(new Date(date));
}

export default class DashboardUpcomingEvents extends Component {
  @service siteSettings;
  @service discoursePostEventService;
  @service router;

  @tracked events = [];
  @tracked isLoading = true;

  constructor() {
    super(...arguments);

    if (this.isAvailable) {
      this.loadEvents();
    }
  }

  async loadEvents() {
    // Bypassing the event fetching for the styleguide
    if (this.args.events) {
      this.events = this.args.events;
      this.isLoading = false;
      return;
    }
    const communityCategoryId = this.communityCategoryId;
    if (!communityCategoryId) {
      this.isLoading = false;
      return;
    }

    this.events = await this.discoursePostEventService.fetchEvents({
      category_id: communityCategoryId,
      include_subcategories: true,
      include_ongoing: true,
      after: moment().startOf("day").toISOString(),
      limit: "4",
      order: "asc",
    });
    this.isLoading = false;
  }

  get communityCategoryId() {
    return this.args.model?.community?.category?.id;
  }

  get calendarUrl() {
    if (this.communityCategoryId) {
      return this.router.urlFor(
        "zlbCommunityCalendar",
        this.communityCategoryId
      );
    }
  }

  get isAvailable() {
    return (
      (this.siteSettings.calendar_enabled ||
        this.siteSettings.discourse_events_enabled) &&
      this.siteSettings.discourse_post_event_enabled &&
      !!optionalRequireEventsModule(
        "discourse/services/discourse-post-event-service"
      )
    );
  }

  <template>
    {{#if this.isAvailable}}
      <section
        class="zlb-community-upcoming-events"
        data-loaded={{unless this.isLoading "true"}}
      >
        <Card
          @title={{i18n "zlb_community.dashboard.upcoming_events.title"}}
          @emoji="🎉"
          @href={{this.calendarUrl}}
          @linkLabel={{i18n "zlb_community.sidebar.calendar"}}
        >
          <:content>
            {{#unless this.isLoading}}
              {{#if this.events.length}}
                <ul role="list" class="zlb-community-upcoming-events-list">
                  {{#each this.events as |event|}}
                    <li>
                      {{formatDate event.startsAt}}
                      <a href={{event.post.url}}>{{or
                          event.name
                          event.post.topic.title
                        }}</a>
                    </li>
                  {{/each}}
                </ul>
              {{else}}
                <p class="zlb-community-no-upcoming-events">{{i18n
                    "zlb_community.dashboard.upcoming_events.no_events"
                  }}</p>
              {{/if}}
            {{/unless}}
          </:content>
        </Card>
      </section>
    {{/if}}
  </template>
}
