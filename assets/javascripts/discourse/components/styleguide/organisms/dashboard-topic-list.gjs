import Component from "@glimmer/component";
import { optionalRequire } from "discourse/lib/utilities";
import DashboardTopicList from "../../dashboard-topic-list";

export default class StyleguideDashboardTopicList extends Component {
  get model() {
    return {
      category: {
        id: 7,
        canCreateTopic: true,
        topic_count: this.args.dummy.topics.slice(0, 3).length,
        url: "/c/styleguide-dashboard-topic-list/7",
      },
      latestTopicList: {
        topics: this.args.dummy.topics.slice(0, 3),
      },
      hotTopicList: {
        topics: this.args.dummy.topics.slice(3, 6),
      },
    };
  }

  get emptyModel() {
    return {
      category: {
        id: 7,
        canCreateTopic: true,
        topic_count: 0,
        url: "/c/styleguide-dashboard-topic-list/7",
      },
      latestTopicList: {
        topics: [],
      },
      hotTopicList: {
        topics: [],
      },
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

  get code() {
    return `
import DashboardTopicList from "discourse/plugins/zlb-community/discourse/components/dashboard-topic-list";

<DashboardTopicList @model={{this.model}} @canCreateTopicOverride={{true}} />
`;
  }

  get emptyCode() {
    return `
import DashboardTopicList from "discourse/plugins/zlb-community/discourse/components/dashboard-topic-list";

<DashboardTopicList @model={{this.emptyModel}} @canCreateTopicOverride={{true}} />
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="<DashboardTopicList>" @code={{this.code}}>
        <this.styleGuideComponent>
          <DashboardTopicList
            @model={{this.model}}
            @canCreateTopicOverride={{true}}
          />
        </this.styleGuideComponent>
      </this.styleGuideExample>

      <this.styleGuideExample
        @title="<DashboardTopicList> - empty"
        @code={{this.emptyCode}}
      >
        <this.styleGuideComponent>
          <DashboardTopicList
            @model={{this.emptyModel}}
            @canCreateTopicOverride={{true}}
          />
        </this.styleGuideComponent>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
