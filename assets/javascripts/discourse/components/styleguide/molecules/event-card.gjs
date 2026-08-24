import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import { schedule } from "@ember/runloop";
import { service } from "@ember/service";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import EventCard from "../../event-card";

const STYLEGUIDE_EVENT_ID = 333;
const STYLEGUIDE_COMMUNITY_CATEGORY_ID = 999;

export default class StyleguideEventCard extends Component {
  @service site;

  @tracked name = "Morning Yoga Circle";
  @tracked startsAt = "2026-04-22T09:00:00";
  @tracked endsAt = "2026-04-22T10:00:00";

  seedStyleguideCategory = () => {
    schedule("afterRender", () => {
      this.site.updateCategory({
        id: STYLEGUIDE_COMMUNITY_CATEGORY_ID,
        name: "Styleguide community",
        slug: "styleguide-community",
        custom_fields: {
          zlb_community_community_group_id: "99",
        },
      });
    });
  };

  get event() {
    return {
      id: STYLEGUIDE_EVENT_ID,
      name: this.name,
      category_id: STYLEGUIDE_COMMUNITY_CATEGORY_ID,
      starts_at: this.startsAt,
      ends_at: this.endsAt,
      chat_enabled: true,
    };
  }

  get eventWithoutLobbyUrl() {
    return {
      id: STYLEGUIDE_EVENT_ID,
      name: this.name,
      starts_at: this.startsAt,
      ends_at: this.endsAt,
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
        <this.styleGuideComponent @tag="With lobby URL">
          <div {{didInsert this.seedStyleguideCategory}}>
            <EventCard @event={{this.event}} />
          </div>
        </this.styleGuideComponent>
        <this.styleGuideComponent @tag="Without lobby URL">
          <EventCard @event={{this.eventWithoutLobbyUrl}} />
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
        </this.controls>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
