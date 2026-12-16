import Component from "@glimmer/component";
import { service } from "@ember/service";
import DashboardHeader from "../../components/dashboard-header.gjs";

export default class DashboardHeaderOutlet extends Component {
  static shouldRender(_outletArgs, _helper, owner) {
    return (
      owner.lookup("service:router").currentRouteName ===
      "zlbCommunityDashboard"
    );
  }

  @service router;

  get model() {
    const route = this.router.currentRoute;
    if (route?.name === "zlbCommunityDashboard") {
      return route.attributes;
    }
  }

  <template>
    {{#if this.model.community}}
      <div class="above-main-container-outlet w-community-margin--end">
        <DashboardHeader @model={{this.model}} />
      </div>
    {{/if}}
  </template>
}
