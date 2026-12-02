import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import DButton from "discourse/components/d-button";
import TopicList from "discourse/components/topic-list/list";
import icon from "discourse/helpers/d-icon";
import Category from "discourse/models/category";
import { i18n } from "discourse-i18n";
import SelectTopicTypeModal from "discourse/plugins/zlb-topic-type-selection/discourse/components/select-topic-type-modal" with {
  discourseImport: "optional",
};

export const DASHBOARD_TOPIC_LIST_CONTEXT =
  "zlb-community-dashboard-topic-list";

class DashboardTopicList extends Component {
  @service composer;
  @service currentUser;
  @service siteSettings;
  @service modal;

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

  get category() {
    return this.args.model.category;
  }

  get categoryRouteModel() {
    return `${Category.slugFor(this.category)}/${this.category.id}`;
  }

  get showTopicActions() {
    return (this.category?.topic_count ?? 0) > 0;
  }

  get canCreateTopic() {
    if (this.args.canCreateTopicOverride !== undefined) {
      return this.args.canCreateTopicOverride;
    }

    return this.currentUser?.can_create_topic && this.category?.canCreateTopic;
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
    if (
      SelectTopicTypeModal &&
      this.siteSettings.zlb_topic_type_selection_enabled
    ) {
      this.modal.show(SelectTopicTypeModal, {
        model: { category: this.args.model.category },
      });
    } else {
      this.composer.openNewTopic({ category: this.args.model.category });
    }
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
        <h2
          class="zlb-community-dashboard-topic-list__heading zlb-community-highlighted-title"
        >{{i18n "zlb_community.dashboard.topic_list.heading"}}</h2>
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
        </div>
      {{/if}}
      <div class="zlb-community-dashboard-topic-list__actions">
        {{#if this.hasTopics}}
          <LinkTo
            @route="discovery.category"
            @model={{this.categoryRouteModel}}
            class="btn qa-dashboard-topic-list-forum-link"
          >
            {{icon "arrow-right"}}
            {{i18n "zlb_community.dashboard.topic_list.forum_link"}}
          </LinkTo>
        {{/if}}

        {{#if this.canCreateTopic}}
          <DButton
            @icon="plus"
            @action={{this.createTopic}}
            @translatedLabel={{i18n
              "zlb_community.dashboard.topic_list.create_topic"
            }}
            class="qa-dashboard-topic-list-create-topic"
          />
        {{/if}}
      </div>
    </section>
  </template>
}

export default DashboardTopicList;
