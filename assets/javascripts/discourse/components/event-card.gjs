import Component from "@glimmer/component";
import moment from "moment";
import DButton from "discourse/components/d-button";
import icon from "discourse/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default class EventCard extends Component {
  get startsAt() {
    return moment(this.args.event.starts_at).format("LLL");
  }

  get endsAt() {
    const start = moment(this.args.event.starts_at);
    const end = moment(this.args.event.ends_at);
    return end.isSame(start, "date") ? end.format("LT") : end.format("LLL");
  }

  <template>
    <article class="zlb-community-card zlb-community-card--event">
      <h2 class="zlb-community-card--event__title">{{@event.name}}</h2>
      <dl class="icon-info">
        <dt>
          {{icon "clock"}}
          <span class="sr-only">{{i18n "zlb_community.event_card.time"}}</span>
        </dt>
        <dd class="qa-event-card-datetime">
          <time datetime={{@event.starts_at}}>{{this.startsAt}}</time>
          –
          <time datetime={{@event.ends_at}}>{{this.endsAt}}</time>
        </dd>
      </dl>
      {{#if @event.lobby_url}}
        <DButton
          @href={{@event.lobby_url}}
          @icon="comment"
          @label="zlb_community.welcome.join_lobby"
          class="btn-primary zlb-community-card__button qa-go-to-lobby"
        />
      {{/if}}
    </article>
  </template>
}
