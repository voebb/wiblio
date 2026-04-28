import { withPluginApi } from "discourse/lib/plugin-api";
import categoryButton from "../components/styleguide/atoms/category-button";
import categoryIcon from "../components/styleguide/atoms/category-icon";
import card from "../components/styleguide/molecules/card";
import dashboardPinnedTopic from "../components/styleguide/molecules/dashboard-pinned-topic";
import eventCard from "../components/styleguide/molecules/event-card";
import expander from "../components/styleguide/molecules/expander";
import header from "../components/styleguide/molecules/header";

export default {
  name: "zlb-community-styleguide",
  initialize() {
    withPluginApi((api) => {
      api.addStyleguideSection?.({
        component: categoryButton,
        id: "zlb-community-category-button",
        category: "atoms",
      });
      api.addStyleguideSection?.({
        component: categoryIcon,
        id: "zlb-community-category-icon",
        category: "atoms",
      });
      api.addStyleguideSection?.({
        component: eventCard,
        id: "zlb-community-event-card",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: card,
        id: "zlb-community-card",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: eventCard,
        id: "zlb-community-event-card",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: dashboardPinnedTopic,
        id: "zlb-community-dashboard-pinned-topic",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: expander,
        id: "zlb-community-expander",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: header,
        id: "zlb-community-header",
        category: "molecules",
      });
    });
  },
};
