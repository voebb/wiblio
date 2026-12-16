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
        id: "w-community-badge",
        category: "atoms",
      });
      api.addStyleguideSection?.({
        component: categoryButton,
        id: "w-community-category-button",
        category: "atoms",
      });
      api.addStyleguideSection?.({
        component: categoryIcon,
        id: "w-community-category-icon",
        category: "atoms",
      });
      api.addStyleguideSection?.({
        component: userPill,
        id: "w-community-user-pill",
        category: "atoms",
      });
      api.addStyleguideSection?.({
        component: eventCard,
        id: "w-community-event-card",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: card,
        id: "w-community-card",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: dashboardForum,
        id: "w-community-dashboard-forum",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: dashboardHeader,
        id: "w-community-dashboard-header",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: dashboardPinnedTopic,
        id: "w-community-dashboard-pinned-topic",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: expander,
        id: "w-community-expander",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: header,
        id: "w-community-header",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: lobbyHeader,
        id: "w-community-lobby-header",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: dashboardUpcomingEvents,
        id: "w-community-dashboard-upcoming-events",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: userPillList,
        id: "w-community-user-pill-list",
        category: "molecules",
      });
      api.addStyleguideSection?.({
        component: lobbyUserList,
        id: "w-community-lobby-user-list",
        category: "organisms",
      });
      api.addStyleguideSection?.({
        component: dashboardTopicList,
        id: "w-community-dashboard-topic-list",
        category: "organisms",
      });
      api.addStyleguideSection?.({
        component: categoryExpander,
        id: "w-community-category-expander",
        category: "organisms",
      });
      api.addStyleguideSection?.({
        component: dashboardGrid,
        id: "w-community-dashboard-grid",
        category: "organisms",
      });
      api.addStyleguideSection?.({
        component: userProfileModal,
        id: "w-community-user-profile-modal",
        category: "organisms",
      });
    });
  },
};
