import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DButton from "discourse/components/d-button";
import TopicList from "discourse/components/topic-list/list";
import { i18n } from "discourse-i18n";

export const DASHBOARD_TOPIC_LIST_CONTEXT =
  "zlb-community-dashboard-topic-list";

class DashboardTopicList extends Component {
  @service composer;

  @tracked selectedFilter = "latest";

  get isHot() {
    return this.selectedFilter === "hot";
  }

  get isLatest() {
    return !this.isHot;
  }

  get activeTopicList() {
    return this.isHot
      ? this.args.model.hotTopicList
      : this.args.model.latestTopicList;
  }

  get topics() {
    return this.activeTopicList?.topics;
  }

  get hasTopics() {
    return (this.topics?.length ?? 0) > 0;
  }

  @action
  showLatest() {
    this.selectedFilter = "latest";
  }

  @action
  showHot() {
    this.selectedFilter = "hot";
  }

  @action
  createTopic() {
    this.composer.openNewTopic({ category: this.args.model.category });
  }

  <template>
    <section class="zlb-community-dashboard-topic-list zlb-community-stack">
      <div class="zlb-community-dashboard-topic-list__filters">
        <DButton
          @action={{this.showLatest}}
          @translatedLabel={{i18n
            "zlb_community.dashboard.topic_list.filters.latest"
          }}
          class="zlb-community-dashboard-topic-list__filter qa-dashboard-topic-list-filter-latest"
        />
        <DButton
          @action={{this.showHot}}
          @translatedLabel={{i18n
            "zlb_community.dashboard.topic_list.filters.hot"
          }}
          class="zlb-community-dashboard-topic-list__filter qa-dashboard-topic-list-filter-hot"
        />
      </div>

      {{#if this.hasTopics}}
        <TopicList
          class="qa-dashboard-topic-list"
          @topics={{this.topics}}
          @showPosters={{true}}
          @hideCategory={{false}}
          @hot={{this.isHot}}
          @listContext={{DASHBOARD_TOPIC_LIST_CONTEXT}}
        />
      {{else}}
        <div class="zlb-community-dashboard-topic-list__empty">
          <h2
            class="zlb-community-dashboard-topic-list__empty-heading qa-dashboard-topic-list-empty-heading"
          >
            {{i18n "zlb_community.dashboard.topic_list.empty_heading"}}
          </h2>

          <p
            class="zlb-community-dashboard-topic-list__empty-text qa-dashboard-topic-list-empty-text"
          >
            {{i18n "zlb_community.dashboard.topic_list.empty"}}
          </p>

          <DButton
            @icon="plus"
            @action={{this.createTopic}}
            @translatedLabel={{i18n
              "zlb_community.dashboard.topic_list.create_topic"
            }}
            class="qa-dashboard-topic-list-create-topic"
          />
        </div>
      {{/if}}
    </section>
  </template>
}

export default DashboardTopicList;
