import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import didUpdate from "@ember/render-modifiers/modifiers/did-update";
import { service } from "@ember/service";
import moment from "moment";
import PluginOutlet from "discourse/components/plugin-outlet";
import lazyHash from "discourse/helpers/lazy-hash";
import getURL from "discourse/lib/get-url";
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

  get rows() {
    const community = this.args.model?.community;
    const lobbies = new Map(
      (community?.event_lobbies ?? []).map(({ event_id, name }) => [
        event_id,
        name,
      ])
    );
    if (this.lobbyEventId) {
      lobbies.set(
        this.lobbyEventId,
        i18n("zlb_community.dashboard.upcoming_events.demo_lobby")
      );
    }

    const rows = (this.eventList.events ?? []).map((event) => {
      const id = Number(event.id);
      return {
        date: formatDate(event.startsAt),
        name: event.name || event.post.topic.title,
        href: event.post.url,
        lobbyUrl: lobbies.delete(id) ? this.#lobbyUrl(id) : null,
      };
    });

    // The calendar is capped and may omit an ongoing or permanent lobby.
    for (const [id, name] of lobbies) {
      rows.push({
        name,
        href: getURL("/p/" + id),
        lobbyUrl: this.#lobbyUrl(id),
      });
    }
    return rows;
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
      const includesPermanent = events.some(
        (event) => Number(event.id) === this.lobbyEventId
      );
      result = { events: events.slice(0, includesPermanent ? 5 : 4) };
    } catch {
      result = { failed: true };
    }
    if (requestId === this.#requestId && !this.isDestroying) {
      this.eventList = result;
    }
  }

  #lobbyUrl(eventId) {
    return this.router.urlFor(
      "zlbCommunityLobby",
      this.communityCategoryId,
      eventId
    );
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
              {{/if}}
              {{#let this.rows as |rows|}}
                {{#if rows.length}}
                  <ul class="w-community-upcoming-events-list" role="list">
                    {{#each rows as |row|}}
                      <li class="w-community-upcoming-events__row">
                        {{#if row.date}}<span>{{row.date}}</span>{{/if}}
                        <a
                          class="w-community-upcoming-events__name"
                          href={{row.href}}
                          title={{row.name}}
                        >{{row.name}}</a>
                        {{#if row.lobbyUrl}}
                          <a
                            class="w-community-upcoming-events__lobby qa-dashboard-lobby"
                            aria-label={{i18n
                              "zlb_community.dashboard.upcoming_events.event_lobby"
                              name=row.name
                            }}
                            href={{row.lobbyUrl}}
                          >{{i18n
                              "zlb_community.dashboard.upcoming_events.lobby"
                            }}</a>
                        {{/if}}
                      </li>
                    {{/each}}
                  </ul>
                {{else}}{{#unless this.eventList.failed}}
                    <p class="w-community-no-upcoming-events">{{i18n
                        "zlb_community.dashboard.upcoming_events.no_events"
                      }}</p>
                  {{/unless}}{{/if}}
              {{/let}}
            {{/unless}}
          </:content>
        </Card>
      </section>
    {{/if}}
  </template>
}
