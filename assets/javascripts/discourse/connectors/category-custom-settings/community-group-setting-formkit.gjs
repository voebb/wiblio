import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { hash } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import GroupChooser from "discourse/select-kit/components/group-chooser";
import { i18n } from "discourse-i18n";

export default class CommunityGroupSettingFormkit extends Component {
  static shouldRender(args, context) {
    return (
      context.siteSettings.zlb_community_enabled &&
      context.siteSettings.enable_simplified_category_creation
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
    this.args.outletArgs.form.set(
      "custom_fields.zlb_community_community_group_id",
      this.groupId
    );
  }

  <template>
    {{#let @outletArgs.form as |form|}}
      <form.Section @title={{i18n "zlb_community.category_setting.title"}}>
        <form.Container
          @title={{i18n "zlb_community.category_setting.community_group"}}
          data-testid="community-group-settings"
        >
          <GroupChooser
            @content={{this.site.groups}}
            @value={{this.communityGroupId}}
            @onChange={{this.onGroupChange}}
            @options={{hash maximum=1}}
          />
        </form.Container>
      </form.Section>
    {{/let}}
  </template>
}
