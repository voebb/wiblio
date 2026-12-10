import TopicList from "discourse/components/topic-list/list";

export const DASHBOARD_PINNED_TOPIC_LIST_CONTEXT =
  "zlb-community-dashboard-pinned-topic";

export default <template>
  <TopicList
    class="qa-dashboard-pinned-topic"
    @topics={{@model.categoryDefinitionTopics}}
    @showPosters={{true}}
    @hideCategory={{true}}
    @expandAllPinned={{true}}
    @listContext={{DASHBOARD_PINNED_TOPIC_LIST_CONTEXT}}
  />
</template>
