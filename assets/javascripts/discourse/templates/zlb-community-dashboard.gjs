import DashboardHeader from "../components/dashboard-header";
import DashboardPinnedTopic from "../components/dashboard-pinned-topic";

export default <template>
  <DashboardHeader @model={{@controller.model}} />
  <DashboardPinnedTopic @model={{@controller.model}} />
</template>
