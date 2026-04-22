import Component from "@glimmer/component";
import DButton from "discourse/components/d-button";
import icon from "discourse/helpers/d-icon";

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
    <div class="zlb-community-event-card">
      <h3>{{@event.name}}</h3>
      <p>
        {{icon "clock"}}
        <time datetime={{@event.starts_at}}>{{this.startsAt}}</time>
        –
        <time datetime={{@event.ends_at}}>{{this.endsAt}}</time>
      </p>
      {{#if @event.chat_channel_url}}
        <DButton
          @href={{@event.chat_channel_url}}
          @icon="comment"
          @label="zlb_community.welcome.join_lobby"
          class="btn-primary"
        />
      {{/if}}
    </div>
  </template>
}
