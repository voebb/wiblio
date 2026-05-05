import DashboardHeader from "../components/dashboard-header";
import DashboardPinnedTopic from "../components/dashboard-pinned-topic";
import DashboardUpcomingEvents from "../components/dashboard-upcoming-events";

export default <template>
  <DashboardHeader @model={{@controller.model}} />
  <DashboardPinnedTopic @model={{@controller.model}} />
  <DashboardUpcomingEvents @model={{@controller.model}} />
</template>
