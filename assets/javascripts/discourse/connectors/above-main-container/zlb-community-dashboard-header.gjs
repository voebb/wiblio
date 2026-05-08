import Component from "@glimmer/component";
import { service } from "@ember/service";
import DashboardHeader from "../../components/dashboard-header";

export default class DashboardHeaderOutlet extends Component {
  static shouldRender(_outletArgs, _helper, owner) {
    return (
      owner.lookup("service:router").currentRouteName ===
      "zlbCommunityDashboard"
    );
  }

  @service router;

  get model() {
    return this.router.currentRoute.attributes;
  }

  <template>
    <div class="above-main-container-outlet zlb-community-margin--end">
      <DashboardHeader @model={{this.model}} />
    </div>
  </template>
}
