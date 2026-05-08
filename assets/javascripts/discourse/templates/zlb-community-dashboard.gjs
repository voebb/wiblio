import DashboardForum from "../components/dashboard-forum";
import DashboardPinnedTopic from "../components/dashboard-pinned-topic";
import DashboardTopicList from "../components/dashboard-topic-list";
import DashboardUpcomingEvents from "../components/dashboard-upcoming-events";

export default <template>
  <div class="zlb-community-grid zlb-community-grid--dashboard">
    <div class="zlb-community-grid">
      <DashboardPinnedTopic @model={{@controller.model}} />
      <DashboardUpcomingEvents @model={{@controller.model}} />
      <DashboardForum @model={{@controller.model}} />
    </div>
    <DashboardTopicList @model={{@controller.model}} />
  </div>
</template>
