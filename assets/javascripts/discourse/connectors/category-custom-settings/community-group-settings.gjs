import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { hash } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import GroupChooser from "discourse/select-kit/components/group-chooser";
import { i18n } from "discourse-i18n";

const GroupField = <template>
  {{#if @form}}
    <@form.Section @title={{i18n "zlb_community.category_setting.title"}}>
      <@form.Container
        @title={{i18n "zlb_community.category_setting.community_group"}}
        data-testid="community-group-settings"
      >
        {{yield}}
      </@form.Container>
    </@form.Section>
  {{else}}
    <section class="community-group-setting" ...attributes>
      <h3>{{i18n "zlb_community.category_setting.title"}}</h3>
      <section class="field">
        <label>{{i18n "zlb_community.category_setting.community_group"}}</label>
        {{yield}}
      </section>
    </section>
  {{/if}}
</template>;

export default class CommunityGroupSetting extends Component {
  static shouldRender(args, context) {
    return context.siteSettings.zlb_community_enabled;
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
    const { category, form } = this.args.outletArgs;
    this.groupId = groupIds[0] ?? null;
    (form ?? category).set(
      "custom_fields.zlb_community_community_group_id",
      this.groupId
    );
  }

  <template>
    <GroupField @form={{@outletArgs.form}} ...attributes>
      <GroupChooser
        @content={{this.site.groups}}
        @value={{this.communityGroupId}}
        @onChange={{this.onGroupChange}}
        @options={{hash maximum=1}}
      />
    </GroupField>
  </template>
}
