import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import didUpdate from "@ember/render-modifiers/modifiers/did-update";
import { service } from "@ember/service";
import moment from "moment";
import PluginOutlet from "discourse/components/plugin-outlet";
import lazyHash from "discourse/helpers/lazy-hash";
import { or } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import { optionalRequireEventsModule } from "../lib/events-plugin.js";
import Card from "./card.gjs";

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

  @tracked eventList = { loading: true };
  #requestId = 0;

  get communityCategoryId() {
    return this.args.model?.community?.category?.id;
  }

  get lobbyEventId() {
    return this.args.model?.community?.lobby_event_id;
  }

  get lobbyUrl() {
    if (this.lobbyEventId && this.communityCategoryId) {
      return this.router.urlFor(
        "zlbCommunityLobby",
        this.communityCategoryId,
        this.lobbyEventId
      );
    }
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

  @action
  async loadEvents() {
    const requestId = ++this.#requestId;
    this.eventList = { loading: true };
    let result;
    try {
      const events = this.args.events ?? (await this.#fetchEvents());
      result = {
        events: this.lobbyEventId
          ? events
              .filter((event) => Number(event.id) !== this.lobbyEventId)
              .slice(0, 4)
          : events,
      };
    } catch {
      result = { failed: true };
    }
    if (requestId === this.#requestId && !this.isDestroying) {
      this.eventList = result;
    }
  }

  #fetchEvents() {
    if (!this.communityCategoryId) {
      return [];
    }
    return this.discoursePostEventService.fetchEvents({
      category_id: this.communityCategoryId,
      include_subcategories: true,
      include_ongoing: true,
      after: moment().startOf("day").toISOString(),
      limit: this.lobbyEventId ? "5" : "4",
      order: "asc",
    });
  }

  <template>
    {{#if this.isAvailable}}
      <section
        class="w-community-upcoming-events"
        data-loaded={{unless this.eventList.loading "true"}}
        {{didInsert this.loadEvents}}
        {{didUpdate this.loadEvents this.communityCategoryId @events}}
      >
        <Card
          @emoji="🎉"
          @href={{this.calendarUrl}}
          @linkLabel={{i18n "zlb_community.sidebar.calendar"}}
          @title={{i18n "zlb_community.dashboard.upcoming_events.title"}}
        >
          <:content>
            <PluginOutlet
              @name="wiblio-function-help"
              @outletArgs={{lazyHash
                feature="calendar"
                categoryId=this.communityCategoryId
              }}
            />
            {{#unless this.eventList.loading}}
              {{#if this.eventList.failed}}
                <p role="alert">{{i18n
                    "zlb_community.dashboard.upcoming_events.load_error"
                  }}
                  <PluginOutlet
                    @name="wiblio-function-help"
                    @outletArgs={{lazyHash
                      feature="calendar_error"
                      categoryId=this.communityCategoryId
                    }}
                  />
                </p>
                <DButton
                  class="btn-default retry-events"
                  @action={{this.loadEvents}}
                  @label="zlb_community.dashboard.upcoming_events.retry"
                />
              {{else if this.eventList.events.length}}
                <ul class="w-community-upcoming-events-list" role="list">
                  {{#each this.eventList.events as |event|}}
                    <li>
                      {{formatDate event.startsAt}}
                      <a href={{event.post.url}}>{{or
                          event.name
                          event.post.topic.title
                        }}</a>
                    </li>
                  {{/each}}
                </ul>
              {{else}}{{#unless this.lobbyUrl}}
                  <p class="w-community-no-upcoming-events">{{i18n
                      "zlb_community.dashboard.upcoming_events.no_events"
                    }}</p>
                {{/unless}}{{/if}}
            {{/unless}}
            {{#if this.lobbyUrl}}
              <DButton
                class="btn-default w-community-upcoming-events__lobby qa-dashboard-lobby"
                @href={{this.lobbyUrl}}
                @label="zlb_community.dashboard.upcoming_events.demo_lobby"
              />
            {{/if}}
          </:content>
        </Card>
      </section>
    {{/if}}
  </template>
}
