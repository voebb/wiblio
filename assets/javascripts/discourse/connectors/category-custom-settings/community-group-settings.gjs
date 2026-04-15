import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { hash } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import GroupChooser from "discourse/select-kit/components/group-chooser";
import { i18n } from "discourse-i18n";

export default class CommunityGroupSetting extends Component {
  static shouldRender(args, context) {
    return (
      context.siteSettings.zlb_community_enabled &&
      !context.siteSettings.enable_simplified_category_creation
    );
  }

  @service site;

  @tracked
  groupId =
    this.args.outletArgs.category?.custom_fields
      ?.zlb_community_community_group_id;

  get communityGroupId() {
    return this.groupId ? [this.groupId] : [];
  }

  @action
  onGroupChange(groupIds) {
    this.groupId = groupIds[0] ?? null;
    this.args.outletArgs.category.set(
      "custom_fields.zlb_community_community_group_id",
      this.groupId
    );
  }

  <template>
    <section class="community-group-setting" ...attributes>
      <h3>{{i18n "zlb_community.category_setting.title"}}</h3>

      <section class="field">
        <label>{{i18n "zlb_community.category_setting.community_group"}}</label>
        <GroupChooser
          @content={{this.site.groups}}
          @value={{this.communityGroupId}}
          @onChange={{this.onGroupChange}}
          @options={{hash maximum=1}}
        />
      </section>
    </section>
  </template>
}
