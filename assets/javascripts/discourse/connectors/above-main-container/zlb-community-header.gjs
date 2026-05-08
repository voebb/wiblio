import Component from "@glimmer/component";
import { service } from "@ember/service";
import { i18n } from "discourse-i18n";
import Header from "../../components/header";

const HEADER_ROUTES = {
  zlbCommunityWelcome: {
    title: () => i18n("zlb_community.welcome.title"),
    subtitle: (model) =>
      i18n("zlb_community.welcome.community_name", {
        name: model.community.name,
      }),
  },
  zlbCommunityCalendar: {
    title: () => i18n("zlb_community.calendar.title"),
    subtitle: null,
  },
  "group.index": {
    title: () => i18n("zlb_community.members.title"),
    subtitle: null,
  },
};

export default class HeaderOutlet extends Component {
  static shouldRender(_outletArgs, _helper, owner) {
    const routeName = owner.lookup("service:router").currentRouteName;

    return Object.hasOwn(HEADER_ROUTES, routeName);
  }

  @service router;

  get currentRouteName() {
    return this.router.currentRouteName;
  }

  get model() {
    return this.router.currentRoute.attributes;
  }

  get route() {
    return HEADER_ROUTES[this.currentRouteName];
  }

  get title() {
    return this.route?.title?.();
  }

  get subtitle() {
    return this.route?.subtitle?.(this.model);
  }

  <template>
    <div class="above-main-container-outlet zlb-community-margin--end">
      <Header @title={{this.title}} @subtitle={{this.subtitle}} />
    </div>
  </template>
}
