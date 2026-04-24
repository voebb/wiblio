import Component from "@glimmer/component";
import DButton from "discourse/components/d-button";
import icon from "discourse/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default class EventCard extends Component {
  get startsAt() {
    return new Date(this.args.event.starts_at).toLocaleTimeString([], {
      hour: "2-digit",
      minute: "2-digit",
    });
  }

  get endsAt() {
    return new Date(this.args.event.ends_at).toLocaleTimeString([], {
      hour: "2-digit",
      minute: "2-digit",
    });
  }

  <template>
    <article class="zlb-community-card zlb-community-card--event">
      <h2 class="zlb-community-card--event__title">{{@event.name}}</h2>
      <dl class="icon-info">
        <dt>
          {{icon "clock"}}
          <span class="sr-only">{{i18n "zlb_community.event_card.time"}}</span>
        </dt>
        <dd>
          <time datetime={{@event.starts_at}}>{{this.startsAt}}</time>
          –
          <time datetime={{@event.ends_at}}>{{this.endsAt}}</time>
        </dd>
      </dl>
      {{#if @event.chat_channel_url}}
        <DButton
          @href={{@event.chat_channel_url}}
          @icon="comment"
          @label="zlb_community.welcome.join_lobby"
          class="btn-primary zlb-community-card__button"
        />
      {{/if}}
    </article>
  </template>
}
