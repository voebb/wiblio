import { withPluginApi } from "discourse/lib/plugin-api";
import categoryIcon from "../components/styleguide/atoms/category-icon";
import eventCard from "../components/styleguide/molecules/event-card";
import header from "../components/styleguide/molecules/header";

export default {
  name: "zlb-community-styleguide",
  initialize() {
    withPluginApi((api) => {
      api.addStyleguideSection?.({
        component: categoryIcon,
        id: "zlb-community-category-icon",
        category: "atoms",
      });
      api.addStyleguideSection?.({
        component: header,
        id: "zlb-community-header",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: eventCard,
        id: "zlb-community-event-card",
        category: "molecules",
      });
    });
  },
};
