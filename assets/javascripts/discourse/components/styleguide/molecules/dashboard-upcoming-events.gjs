import Component from "@glimmer/component";
import moment from "moment";
import { optionalRequire } from "discourse/lib/utilities";
import DashboardUpcomingEvents from "../../dashboard-upcoming-events.gjs";

export default class StyleguideDashboardUpcomingEvents extends Component {
  get model() {
    return {
      community: { category_id: 1 },
    };
  }

  get mockEvents() {
    return Array.from({ length: 4 }, (_, i) => ({
      startsAt: moment()
        .add(i + 1, "days")
        .toISOString(),
      name: `Example Event ${i + 1}`,
      post: {
        url: "#",
        topic: { title: `Event Topic ${i + 1}` },
      },
    }));
  }

  get emptyEvents() {
    return [];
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

  get code() {
    return `
      import DashboardUpcomingEvents from "discourse/plugins/zlb-community/discourse/components/dashboard-upcoming-events";

      <DashboardUpcomingEvents @model={{this.model}} />
    `;
  }

  <template>
    {{#if this.styleGuideExample}}
      <this.styleGuideExample
        @title="<DashboardUpcomingEvents> - with events"
        @code={{this.code}}
      >
        <this.styleGuideComponent>
          <DashboardUpcomingEvents
            @model={{this.model}}
            @events={{this.mockEvents}}
          />
        </this.styleGuideComponent>
      </this.styleGuideExample>

      <this.styleGuideExample
        @title="<DashboardUpcomingEvents> - without events"
        @code={{this.code}}
      >
        <this.styleGuideComponent>
          <DashboardUpcomingEvents
            @model={{this.model}}
            @events={{this.emptyEvents}}
          />
        </this.styleGuideComponent>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
