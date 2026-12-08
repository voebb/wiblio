import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import withEventValue from "discourse/helpers/with-event-value";
import { optionalRequire } from "discourse/lib/utilities";
import Topic from "discourse/models/topic";
import DashboardPinnedTopic from "../../dashboard-pinned-topic";

export default class StyleguideDashboardPinnedTopic extends Component {
  @tracked title = "About Test Community";
  @tracked posts_count = 42;

  updateTitle = (value) => {
    this.title = value;
  };

  updatePostsCount = (value) => {
    this.posts_count = Number(value) || 0;
  };

  get model() {
    return {
      categoryDefinitionTopics: [
        Topic.create({
          bumped_at: "2024-01-01T00:00:00.000Z",
          category_id: 1,
          created_at: "2024-01-01T00:00:00.000Z",
          fancy_title: this.title,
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
          posts_count: this.posts_count,
          slug: "about-test-community",
          title: this.title,
          views: 128,
        }),
      ],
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
      import DashboardPinnedTopic from "discourse/plugins/wiblio/discourse/components/dashboard-pinned-topic";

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
