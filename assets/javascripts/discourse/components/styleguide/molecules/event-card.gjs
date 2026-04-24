import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import EventCard from "../../event-card";

export default class StyleguideEventCard extends Component {
  @tracked name = "Morning Yoga Circle";
  @tracked startsAt = "2026-04-22T09:00:00";
  @tracked endsAt = "2026-04-22T10:00:00";
  @tracked chatChannelUrl = "/chat/c/lobby/1";

  toggleChatChannelUrl = () => {
    this.chatChannelUrl = this.chatChannelUrl ? null : "/chat/c/lobby/1";
  };

  get event() {
    return {
      name: this.name,
      starts_at: this.startsAt,
      ends_at: this.endsAt,
      chat_channel_url: this.chatChannelUrl,
    };
  }

  get styleGuideExample() {
    return optionalRequire(
      "discourse/plugins/styleguide/discourse/components/styleguide-example"
    );
  }

  get styleGuideComponent() {
    return optionalRequire(
      "discourse/plugins/styleguide/discourse/components/styleguide/component"
    );
  }

  get controls() {
    return optionalRequire(
      "discourse/plugins/styleguide/discourse/components/styleguide/controls"
    );
  }

  get row() {
    return optionalRequire(
      "discourse/plugins/styleguide/discourse/components/styleguide/controls/row"
    );
  }

  get toggle() {
    return optionalRequire(
      "discourse/plugins/styleguide/discourse/components/styleguide/controls/toggle"
    );
  }

  get code() {
    return `
import EventCard from "discourse/plugins/zlb-community/discourse/components/event-card";

<EventCard @event={{this.event}} />
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<EventCard>" @code={{this.code}}>
        <this.styleGuideComponent>
          <EventCard @event={{this.event}} />
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="@event.name">
            <input
              type="text"
              value={{this.name}}
              {{on "input" (withEventValue (fn (mut this.name)))}}
            />
          </this.row>
          <this.row @name="@event.starts_at">
            <input
              type="datetime-local"
              value={{this.startsAt}}
              {{on "input" (withEventValue (fn (mut this.startsAt)))}}
            />
          </this.row>
          <this.row @name="@event.ends_at">
            <input
              type="datetime-local"
              value={{this.endsAt}}
              {{on "input" (withEventValue (fn (mut this.endsAt)))}}
            />
          </this.row>
          <this.row @name="@event.chat_channel_url">
            <this.toggle
              @enabled={{this.chatChannelUrl}}
              @action={{this.toggleChatChannelUrl}}
            />
          </this.row>
        </this.controls>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
