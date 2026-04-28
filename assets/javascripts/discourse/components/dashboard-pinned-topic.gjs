import Component from "@glimmer/component";
import { cached } from "@glimmer/tracking";
import { service } from "@ember/service";
import TopicList from "discourse/components/topic-list/list";
import TopicListModel from "discourse/models/topic-list";

export const DASHBOARD_PINNED_TOPIC_LIST_CONTEXT =
  "zlb-community-dashboard-pinned-topic";

export default class DashboardPinnedTopic extends Component {
  @service store;

  @cached
  get topics() {
    return TopicListModel.topicsFrom(
      this.store,
      this.args.model.pinned_topic_list
    );
  }

  <template>
    <TopicList
      class="qa-dashboard-pinned-topic"
      @topics={{this.topics}}
      @showPosters={{true}}
      @hideCategory={{true}}
      @expandAllPinned={{true}}
      @listContext={{DASHBOARD_PINNED_TOPIC_LIST_CONTEXT}}
    />
  </template>
}
