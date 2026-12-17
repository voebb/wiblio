import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { hash } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";
import ComboBox from "discourse/select-kit/components/combo-box";
import UserChooser from "discourse/select-kit/components/user-chooser";
import DButton from "discourse/ui-kit/d-button";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

const prefix = "admin.wiblio_permissions.";
const statuses = { allowed: "check", denied: "lock", disabled: "circle-info" };

export default class CommunityPermissions extends Component {
  @tracked usernames = [];
  @tracked communityId = this.args.options.communities[0]?.id;
  @tracked permission = "community.manage";
  @tracked childId = null;
  @tracked target = "";
  @tracked result;
  @tracked error = false;
  @tracked busy = false;
  sequence = 0;

  get community() {
    return this.args.options.communities.find(
      (item) => item.id === this.communityId
    );
  }

  get actionChoices() {
    return this.args.options.actions.map(({ id, scope }) => ({
      id,
      scope,
      name: i18n(prefix + "actions." + id.replace(".", "_")),
    }));
  }

  get scope() {
    return this.actionChoices.find((item) => item.id === this.permission)
      ?.scope;
  }

  get showCategories() {
    return this.scope !== "community" && this.community.children.length > 0;
  }

  get categories() {
    const { id, name, children } = this.community;
    return [{ id, name: i18n(prefix + "root", { name }) }, ...children];
  }

  get categoryId() {
    return this.childId ?? this.communityId;
  }

  get needsId() {
    return ["post", "topic", "reviewable"].includes(this.scope);
  }

  get targetLabel() {
    return i18n(prefix + this.scope);
  }

  get targetTip() {
    return i18n(prefix + this.scope + "_tip");
  }

  get disabled() {
    return (
      this.busy ||
      !this.usernames.length ||
      !this.community ||
      !this.scope ||
      (this.needsId && !/^[1-9]\d{0,17}$/.test(this.target))
    );
  }

  get outcome() {
    const { decision, management, path } = this.result;
    const hint =
      decision === "denied"
        ? "hints." + this.permission.replace(".", "_")
        : decision + "_tip";
    const links = { category: "edit", group: "group", post: "open_post" };
    return {
      icon: statuses[decision],
      title: i18n(
        prefix +
          (this.result.reason === "no_handout" ? "missing_handout" : decision)
      ),
      description: this.result.reason
        ? i18n(prefix + "reasons." + this.result.reason)
        : i18n(prefix + hint),
      link: i18n(prefix + links[management]),
      path,
    };
  }

  clear() {
    this.sequence++;
    this.busy = false;
    this.error = false;
    this.result = null;
  }

  @action
  selectAccount(usernames) {
    this.clear();
    this.usernames = usernames;
  }

  @action
  selectCommunity(id) {
    this.clear();
    this.communityId = id;
    this.childId = null;
    this.target = "";
  }

  @action
  selectCategory(id) {
    this.clear();
    this.childId = id === this.communityId ? null : id;
    this.target = "";
  }

  @action
  selectAction(id) {
    this.clear();
    this.permission = id;
    if (this.scope === "community") {
      this.childId = null;
    }
    this.target = "";
  }

  @action
  updateTarget(event) {
    this.clear();
    this.target = event.target.value;
  }

  @action
  async inspect() {
    if (this.disabled) {
      return;
    }
    this.clear();
    const sequence = this.sequence;
    const data = {
      username: this.usernames[0],
      category_id: this.communityId,
      permission: this.permission,
    };
    if (this.childId) {
      data.child_id = this.childId;
    }
    if (this.needsId) {
      data.target_id = this.target;
    }
    this.busy = true;
    try {
      const result = await ajax("/admin/plugins/wiblio/permissions.json", {
        type: "POST",
        contentType: "application/json",
        data: JSON.stringify(data),
      });
      if (sequence === this.sequence && !this.isDestroying) {
        this.result = result;
      }
    } catch {
      if (sequence === this.sequence && !this.isDestroying) {
        this.error = true;
      }
    } finally {
      if (sequence === this.sequence && !this.isDestroying) {
        this.busy = false;
      }
    }
  }

  <template>
    <section class="w-permissions">
      <p class="w-permissions__intro">{{i18n
          "admin.wiblio_permissions.summary"
        }}</p>
      {{#if @options.communities.length}}
        <div class="w-permissions__fields">
          <div class="w-permissions__field">
            <span>{{i18n "admin.wiblio_permissions.username"}}</span>
            <UserChooser
              @onChange={{this.selectAccount}}
              @options={{hash
                maximum=1
                excludeCurrentUser=false
                headerAriaLabel=(i18n "admin.wiblio_permissions.username")
              }}
              @value={{this.usernames}}
            />
          </div>
          <div class="w-permissions__field">
            <span>{{i18n "admin.wiblio_permissions.community"}}</span>
            <ComboBox
              class="w-permissions__community"
              @content={{@options.communities}}
              @onChange={{this.selectCommunity}}
              @options={{hash
                headerAriaLabel=(i18n "admin.wiblio_permissions.community")
              }}
              @value={{this.communityId}}
            />
          </div>
          <div class="w-permissions__field">
            <span>{{i18n "admin.wiblio_permissions.action"}}</span>
            <ComboBox
              class="w-permissions__action"
              @content={{this.actionChoices}}
              @onChange={{this.selectAction}}
              @options={{hash
                filterable=true
                headerAriaLabel=(i18n "admin.wiblio_permissions.action")
              }}
              @value={{this.permission}}
            />
          </div>
          {{#if this.showCategories}}
            <div class="w-permissions__field">
              <span>{{i18n "admin.wiblio_permissions.category"}}</span>
              <ComboBox
                class="w-permissions__category"
                @content={{this.categories}}
                @onChange={{this.selectCategory}}
                @options={{hash
                  headerAriaLabel=(i18n "admin.wiblio_permissions.category")
                }}
                @value={{this.categoryId}}
              />
            </div>
          {{/if}}
          {{#if this.needsId}}
            <div class="w-permissions__field">
              <label for="w-permissions-target">{{this.targetLabel}}</label>
              <input
                aria-describedby="w-permissions-tip"
                id="w-permissions-target"
                min="1"
                type="number"
                value={{this.target}}
                {{on "input" this.updateTarget}}
              />
              <small id="w-permissions-tip">{{this.targetTip}}</small>
            </div>
          {{/if}}
        </div>
        <DButton
          class="btn-primary"
          @action={{this.inspect}}
          @disabled={{this.disabled}}
          @icon="magnifying-glass"
          @label="admin.wiblio_permissions.check"
        />
        <div aria-live="polite" role="status">
          {{#if this.busy}}
            <p>{{i18n "admin.wiblio_permissions.busy"}}</p>
          {{else if this.error}}
            <p class="w-permissions__error">{{i18n
                "admin.wiblio_permissions.error"
              }}</p>
          {{else if this.result}}
            {{#let this.outcome as |result|}}
              <div
                class="w-permissions__result"
                data-decision={{this.result.decision}}
              >
                <strong class="w-permissions__decision">{{dIcon
                    result.icon
                  }}{{result.title}}</strong>
                <p>{{result.description}}</p>
                <a href={{result.path}}>{{result.link}}{{dIcon
                    "arrow-right"
                  }}</a>
              </div>
            {{/let}}
          {{/if}}
        </div>
      {{else}}
        <p class="w-permissions__empty">{{i18n
            "admin.wiblio_permissions.empty"
          }}</p>
      {{/if}}
    </section>
  </template>
}
