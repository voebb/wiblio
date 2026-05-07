import { withPluginApi } from "discourse/lib/plugin-api";
import badge from "../components/styleguide/atoms/badge";
import categoryButton from "../components/styleguide/atoms/category-button";
import categoryIcon from "../components/styleguide/atoms/category-icon";
import userPill from "../components/styleguide/atoms/user-pill";
import card from "../components/styleguide/molecules/card";
import dashboardForum from "../components/styleguide/molecules/dashboard-forum";
import dashboardHeader from "../components/styleguide/molecules/dashboard-header";
import dashboardPinnedTopic from "../components/styleguide/molecules/dashboard-pinned-topic";
import dashboardUpcomingEvents from "../components/styleguide/molecules/dashboard-upcoming-events";
import eventCard from "../components/styleguide/molecules/event-card";
import expander from "../components/styleguide/molecules/expander";
import header from "../components/styleguide/molecules/header";
import lobbyHeader from "../components/styleguide/molecules/lobby-header";
import userPillList from "../components/styleguide/molecules/user-pill-list";
import categoryExpander from "../components/styleguide/organisms/category-expander";
import dashboardGrid from "../components/styleguide/organisms/dashboard-grid";
import dashboardTopicList from "../components/styleguide/organisms/dashboard-topic-list";
import lobbyUserList from "../components/styleguide/organisms/lobby-user-list";
import userProfileModal from "../components/styleguide/organisms/user-profile-modal";

export default {
  name: "zlb-community-styleguide",
  initialize() {
    withPluginApi((api) => {
      api.addStyleguideSection?.({
        component: badge,
        id: "zlb-community-badge",
        category: "atoms",
      });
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
        component: userPill,
        id: "zlb-community-user-pill",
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
        component: dashboardForum,
        id: "zlb-community-dashboard-forum",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: dashboardHeader,
        id: "zlb-community-dashboard-header",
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
      api.addStyleguideSection?.({
        component: lobbyHeader,
        id: "zlb-community-lobby-header",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: dashboardUpcomingEvents,
        id: "zlb-community-dashboard-upcoming-events",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: userPillList,
        id: "zlb-community-user-pill-list",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: lobbyUserList,
        id: "zlb-community-lobby-user-list",
        category: "organisms",
      });
      api.addStyleguideSection?.({
        component: dashboardTopicList,
        id: "zlb-community-dashboard-topic-list",
        category: "organisms",
      });
      api.addStyleguideSection?.({
        component: categoryExpander,
        id: "zlb-community-category-expander",
        category: "organisms",
      });
      api.addStyleguideSection?.({
        component: dashboardGrid,
        id: "zlb-community-dashboard-grid",
        category: "organisms",
      });
      api.addStyleguideSection?.({
        component: userProfileModal,
        id: "zlb-community-user-profile-modal",
        category: "organisms",
      });
    });
  },
};
