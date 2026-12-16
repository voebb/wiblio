import { withPluginApi } from "discourse/lib/plugin-api";

export default {
  name: "zlb-community-members-group-navigation",

  initialize(container) {
    const GROUP_NAVIGATION_CLASS = "hide-members-group-navigation";
    withPluginApi((api) => {
      function isMembersRoute(route) {
        return route && route.name === "group.index";
      }
      function isGroupOwner(currentUser, route) {
        const groupName = route.parent?.params?.name;
        return (
          groupName &&
          currentUser.visibleGroups?.some(
            (group) => group.name === groupName && group.owner
          )
        );
      }
      function groupOwner(currentUser, route) {
        return (
          currentUser &&
          isMembersRoute(route) &&
          isGroupOwner(currentUser, route)
        );
      }

      function toggleMembersGroupNavigation(route) {
        const currentUser = api.getCurrentUser();

        if (
          !currentUser ||
          currentUser.moderator ||
          currentUser.admin ||
          groupOwner(currentUser, route)
        ) {
          document.body.classList.remove(GROUP_NAVIGATION_CLASS);
        } else {
          document.body.classList.add(GROUP_NAVIGATION_CLASS);
        }
      }

      api.onPageChange((path) => {
        const router = container.lookup("service:router");
        const route = router.recognize(path);
        toggleMembersGroupNavigation(route);
      });
    });
  },
};
