import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import moment from "moment";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import Topic from "discourse/models/topic";
import DashboardForum from "../../dashboard-forum";
import DashboardPinnedTopic from "../../dashboard-pinned-topic";
import DashboardTopicList from "../../dashboard-topic-list";
import DashboardUpcomingEvents from "../../dashboard-upcoming-events";

export default class StyleguideDashboardGrid extends Component {
  @tracked topicCount = 5;
  @tracked subcategoryCount = 6;
  @tracked showEvents = true;

  allSubcategories = [
    {
      id: 1,
      name: "Category with icon",
      style_type: "icon",
      slug: "slug1",
      icon: "far-circle",
    },
    {
      id: 2,
      name: "Category with emoji",
      slug: "slug2",
      style_type: "emoji",
      emoji: "wave",
    },
    {
      id: 3,
      name: "Category with square",
      slug: "slug3",
      style_type: "square",
      color: "0088cc",
    },
    {
      id: 4,
      name: "Category with icon",
      style_type: "icon",
      slug: "slug4",
      icon: "pen",
    },
    {
      id: 5,
      name: "Category with emoji",
      slug: "slug5",
      style_type: "emoji",
      emoji: "coconut",
    },
    {
      id: 6,
      name: "Category with square",
      slug: "slug6",
      style_type: "square",
      color: "ffc914",
    },
  ];

  updateTopicCount = (value) => {
    const max = this.maxTopics;
    this.topicCount = Math.max(0, Math.min(max, parseInt(value, 10) || 0));
  };

  updateSubcategoryCount = (value) => {
    this.subcategoryCount = Math.max(0, Math.min(6, parseInt(value, 10) || 0));
  };

  toggleEvents = () => {
    this.showEvents = !this.showEvents;
  };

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

  get pinnedModel() {
    return {
      pinnedTopics: [
        Topic.create({
          bumped_at: "2024-01-01T00:00:00.000Z",
          category_id: 1,
          created_at: "2024-01-01T00:00:00.000Z",
          fancy_title: "About Test Community",
          id: 101,
          last_poster_username: "second_tester",
          pinned: true,
          posters: [
            {
              user: {
                id: 1,
                username: "tester",
                name: "First Tester",
                path: "/u/tester",
                avatar_template:
                  "/letter_avatar_proxy/v4/letter/s/4b8a08/{size}.png",
              },
              extras: "latest",
              extraClasses: "latest",
            },
            {
              user: {
                id: 2,
                username: "second_tester",
                name: "Second Tester",
                path: "/u/second_tester",
                avatar_template:
                  "/letter_avatar_proxy/v4/letter/l/e0ac20/{size}.png",
              },
            },
          ],
          posts_count: 42,
          slug: "about-test-community",
          title: "About Test Community",
          views: 128,
        }),
      ],
    };
  }

  get eventsModel() {
    return {
      community: { category_id: 1 },
    };
  }

  get forumModel() {
    return {
      subcategories: this.allSubcategories.slice(0, this.subcategoryCount),
      community: {
        category: {
          id: 1,
          slug: "parent-slug",
        },
      },
    };
  }

  get topicListModel() {
    const topics = this.args.dummy?.topics?.slice(0, this.topicCount) ?? [];
    return {
      category: {
        id: 7,
        canCreateTopic: true,
        topic_count: this.topicCount,
        url: "/c/styleguide-dashboard-grid/7",
      },
      latestTopicList: {
        topics,
      },
      hotTopicList: {
        topics,
      },
    };
  }

  get maxTopics() {
    return this.args.dummy?.topics?.length ?? 12;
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
import DashboardPinnedTopic from "discourse/plugins/zlb-community/discourse/components/dashboard-pinned-topic";
import DashboardUpcomingEvents from "discourse/plugins/zlb-community/discourse/components/dashboard-upcoming-events";
import DashboardForum from "discourse/plugins/zlb-community/discourse/components/dashboard-forum";
import DashboardTopicList from "discourse/plugins/zlb-community/discourse/components/dashboard-topic-list";

<div class="zlb-community-grid zlb-community-grid--dashboard">
  <DashboardPinnedTopic @model={{this.pinnedModel}} />
  <DashboardUpcomingEvents @model={{this.eventsModel}} @events={{this.mockEvents}} />
  <DashboardForum @model={{this.forumModel}} />
  <DashboardTopicList @model={{this.topicListModel}} @canCreateTopicOverride={{true}} />
</div>
`;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample @title="Dashboard Grid" @code={{this.code}}>
        <this.styleGuideComponent>
          <div class="zlb-community-grid zlb-community-grid--dashboard">
            <DashboardPinnedTopic @model={{this.pinnedModel}} />
            {{#if this.showEvents}}
              <DashboardUpcomingEvents
                @model={{this.eventsModel}}
                @events={{this.mockEvents}}
              />
            {{/if}}
            <DashboardForum @model={{this.forumModel}} />
            <DashboardTopicList
              @model={{this.topicListModel}}
              @canCreateTopicOverride={{true}}
            />
          </div>
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="Topic list items">
            <input
              type="range"
              value={{this.topicCount}}
              {{on "input" (withEventValue this.updateTopicCount)}}
              min="0"
              max={{this.maxTopics}}
              step="1"
            />
            {{this.topicCount}}
            topics
          </this.row>
          <this.row @name="Subcategories">
            <input
              type="range"
              value={{this.subcategoryCount}}
              {{on "input" (withEventValue this.updateSubcategoryCount)}}
              min="0"
              max="6"
              step="1"
            />
            {{this.subcategoryCount}}
            subcategories
          </this.row>
          <this.row @name="Show events (Calendar plugin enabled)">
            <input
              type="checkbox"
              checked={{this.showEvents}}
              {{on "change" this.toggleEvents}}
            />
          </this.row>
        </this.controls>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
