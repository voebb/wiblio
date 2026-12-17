import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { withPluginApi } from "discourse/lib/plugin-api";
import CommunityInbox from "../components/community-inbox.gjs";
import CommunityPostVisibility from "../components/community-post-visibility.gjs";
import CommunityPost from "../components/modal/community-post.gjs";

export default {
  name: "zlb-community-management",
  initialize() {
    withPluginApi((api) => {
      if (!api.getCurrentUser()) {
        return;
      }
      api.replaceIcon("notification.wiblio_membership", "users");
      api.renderInOutlet("above-main-container", CommunityInbox);
      api.registerValueTransformer(
        "post-menu-buttons",
        ({ value: dag, context: { post, collapsedButtons } }) => {
          if (post.can_manage_community_post) {
            dag.add("wiblio-visibility", CommunityPostVisibility);
            collapsedButtons.hide("wiblio-visibility");
          }
        }
      );
      api.addPostAdminMenuButton((post) => {
        if (post.can_manage_community_post) {
          return {
            icon: "users",
            label: "zlb_manage.post",
            className: "w-manage-post",
            action: async () => {
              try {
                const history = await ajax(
                  "/zlb-community/posts/" + post.id + "/moderation.json",
                  {
                    data: { topic_id: post.topic_id },
                  }
                );
                api.container
                  .lookup("service:modal")
                  .show(CommunityPost, { model: { post, history } });
              } catch (error) {
                popupAjaxError(error);
              }
            },
          };
        }
      });
    });
  },
};
