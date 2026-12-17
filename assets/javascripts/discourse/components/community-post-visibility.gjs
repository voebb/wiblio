import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import communityRequest from "../lib/community-request";

export default class CommunityPostVisibility extends Component {
  @service dialog;

  get label() {
    return this.args.post.hidden ? "zlb_manage.unhide" : "zlb_manage.hide";
  }

  @action
  async changeVisibility() {
    const { post } = this.args;
    const path = "posts/" + post.id + "/moderation";
    const operation = post.hidden ? "unhide" : "hide";
    const topicId = post.topic_id;

    try {
      const status = await ajax("/zlb-community/" + path + ".json", {
        data: { topic_id: topicId },
      });
      if (status.pending_post) {
        this.dialog.alert(i18n("zlb_manage.review_required"));
        return;
      }
      if (!status["can_" + operation]) {
        this.dialog.alert(i18n("zlb_manage.visibility_unavailable"));
        return;
      }
      this.dialog.confirm({
        message: i18n(
          "zlb_manage.confirm_" +
            operation +
            (post.post_number === 1 ? "_topic" : "")
        ),
        confirmButtonLabel: "zlb_manage." + operation,
        didConfirm: async () => {
          try {
            await communityRequest(path, { topic_id: topicId, operation });
            window.location.reload();
          } catch (error) {
            popupAjaxError(error);
          }
        },
      });
    } catch (error) {
      popupAjaxError(error);
    }
  }

  <template>
    <DButton
      class="wiblio-post-visibility"
      ...attributes
      @action={{this.changeVisibility}}
      @ariaLabel={{this.label}}
      @icon={{if @post.hidden "far-eye" "far-eye-slash"}}
      @label={{if @showLabel this.label}}
      @title={{this.label}}
    />
  </template>
}
