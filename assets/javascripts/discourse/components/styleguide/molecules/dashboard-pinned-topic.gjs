import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import DashboardPinnedTopic from "../../dashboard-pinned-topic.gjs";

export default class StyleguideDashboardPinnedTopic extends Component {
  @tracked title = "About Test Community";
  @tracked posts_count = 42;
  @tracked topicVersion = 1;

  updateTitle = (value) => {
    this.title = value;
    this.topicVersion++;
  };

  updatePostsCount = (value) => {
    this.posts_count = Number(value) || 0;
    this.topicVersion++;
  };

  get model() {
    return {
      pinned_topic_list: {
        topic_list: {
          topics: [
            {
              id: this.topicVersion,
              title: this.title,
              fancy_title: this.title,
              slug: "about-test-community",
              reply_count: Math.max(this.posts_count - 1, 0),
              like_count: 7,
              posts_count: this.posts_count,
              views: 128,
              bumped_at: "2024-01-01T00:00:00.000Z",
              created_at: "2024-01-01T00:00:00.000Z",
              posters: [{ user_id: 1, extras: "latest" }, { user_id: 2 }],
            },
          ],
        },
        users: [
          {
            id: 1,
            username: "tester",
            name: "First Tester",
            avatar_template:
              "/letter_avatar_proxy/v4/letter/s/4b8a08/{size}.png",
          },
          {
            id: 2,
            username: "second_tester",
            name: "Second Tester",
            avatar_template:
              "/letter_avatar_proxy/v4/letter/l/e0ac20/{size}.png",
          },
        ],
        primary_groups: [],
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

      <DashboardPinnedTopic @model={{this.model}} />
    `;
  }

  <template>
    {{! template-lint-disable no-potential-path-strings}}
    {{#if this.styleGuideExample}}
      <this.styleGuideExample
        @title="<DashboardPinnedTopic>"
        @code={{this.code}}
      >
        <this.styleGuideComponent>
          <DashboardPinnedTopic @model={{this.model}} />
        </this.styleGuideComponent>

        <this.controls>
          <this.row @name="@title">
            <input
              type="text"
              value={{this.title}}
              {{on "input" (withEventValue this.updateTitle)}}
            />
          </this.row>
          <this.row @name="@posts_count">
            <input
              type="number"
              value={{this.posts_count}}
              {{on "input" (withEventValue this.updatePostsCount)}}
            />
          </this.row>
        </this.controls>
      </this.styleGuideExample>
    {{/if}}
  </template>
}
