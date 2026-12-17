import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { Input } from "@ember/component";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import PluginOutlet from "discourse/components/plugin-outlet";
import lazyHash from "discourse/helpers/lazy-hash";
import { ajax } from "discourse/lib/ajax";
import { extractError } from "discourse/lib/ajax-error";
import { eq, not, or } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import DColorInput from "discourse/ui-kit/d-color-input" with {
  discourseImport: "optional",
};
import DModal from "discourse/ui-kit/d-modal";
import DPickFilesButton from "discourse/ui-kit/d-pick-files-button";
import { i18n } from "discourse-i18n";
import communityRequest from "../../lib/community-request.js";
import CommunityCategoryStyle from "../community-category-style.gjs";
import CommunityEmojiManagement from "../community-emoji-management.gjs";
import CommunitySelect from "../community-select.gjs";

export default class CommunityManagement extends Component {
  @service appEvents;
  @service siteSettings;

  @tracked data;
  @tracked error;
  @tracked result;
  @tracked busy = false;
  @tracked tab = "categories";
  @tracked selected;
  @tracked name;
  @tracked color;
  @tracked styleType;
  @tracked symbol;
  @tracked privateChild = false;
  @tracked username = "";
  @tracked operation;
  @tracked reason = "";
  @tracked preview;
  @tracked confirmed = false;

  constructor() {
    super(...arguments);
    this.data = this.args.model.settings;
    this.operation = this.memberOperations[0]?.id;
    this.selectCategory(this.data.categories[0]);
  }

  get base() {
    return "c/" + this.args.model.id + "/management";
  }

  get validColor() {
    return /^[0-9a-f]{6}$/i.test(this.color);
  }

  get subcategoryLimitReached() {
    return this.data.subcategory_count >= this.data.subcategory_limit;
  }

  get subcategoryUsage() {
    return i18n(
      this.subcategoryLimitReached
        ? "zlb_manage.subcategories_full"
        : "zlb_manage.subcategories_used",
      {
        used: this.data.subcategory_count,
        limit: this.data.subcategory_limit,
      }
    );
  }

  get categoryChoices() {
    const choices = this.data.categories.map(({ id, name }) => ({ id, name }));
    if (!this.subcategoryLimitReached) {
      choices.push({ id: "new", name: i18n("zlb_manage.create") });
    }
    return choices;
  }

  get selectedId() {
    return this.selected?.id ?? "new";
  }

  get memberOperations() {
    return (this.data.member_operations ?? []).map((id) => ({
      id,
      name: i18n("zlb_manage." + id),
    }));
  }

  get needsReason() {
    return ["ban", "block_all"].includes(this.operation);
  }

  get canSubmitMember() {
    return (
      !this.busy &&
      this.memberOperations.some(({ id }) => id === this.operation) &&
      this.username.trim() &&
      (!this.needsReason || this.reason.trim()) &&
      (this.operation === "invite" || this.confirmed)
    );
  }

  @action
  switchTab(tab) {
    this.tab = tab;
    this.error = this.result = null;
    this.confirmed = false;
  }

  @action
  selectCategory(category) {
    this.selected = category;
    this.name = category?.name || "";
    this.color = category?.color || this.data.categories[0].color;
    this.styleType = category?.style_type ?? "icon";
    this.symbol = category ? category[this.styleType] : "folder";
    this.privateChild = false;
    this.error = null;
  }

  @action
  changeCategory(id) {
    this.selectCategory(
      this.data.categories.find((category) => category.id === id)
    );
  }

  @action
  changeColor(value) {
    this.color = value;
  }

  @action
  selectStyle(type, symbol) {
    this.styleType = type;
    this.symbol = symbol;
  }

  @action
  saveCategory() {
    return this.save("category", {
      target_id: this.selected?.id,
      name: this.name.trim(),
      color: this.color,
      style_type: this.styleType,
      icon: this.styleType === "icon" ? this.symbol : null,
      emoji: this.styleType === "emoji" ? this.symbol : null,
      visibility: this.privateChild ? "moderators" : "members",
    });
  }

  @action
  chooseOperation(operation) {
    this.operation = operation;
    this.confirmed = false;
    this.result = null;
  }

  @action
  changeUsername(event) {
    this.username = event.target.value;
    this.confirmed = false;
    this.result = null;
  }

  @action
  updateMember() {
    if (this.canSubmitMember) {
      return this.save("membership", {
        username: this.username.trim(),
        operation: this.operation,
        reason: this.reason.trim(),
      });
    }
  }

  @action
  async readImage(files) {
    this.preview = null;
    this.error = null;
    const file = files[0];
    if (!file) {
      return;
    }
    if (
      !["image/jpeg", "image/png", "image/webp"].includes(file.type) ||
      file.size > 10485760
    ) {
      this.error = i18n("zlb_manage.invalid_image");
      return;
    }
    this.busy = true;
    try {
      const image = await createImageBitmap(file);
      const canvas = document.createElement("canvas");
      const width = Math.min(image.width, image.height * 3);
      const height = width / 3;
      canvas.width = Math.min(width, 1620);
      canvas.height = Math.round(canvas.width / 3);
      canvas
        .getContext("2d")
        .drawImage(
          image,
          (image.width - width) / 2,
          (image.height - height) / 2,
          width,
          height,
          0,
          0,
          canvas.width,
          canvas.height
        );
      image.close();
      this.preview = canvas.toDataURL("image/jpeg", 0.84);
    } catch {
      this.error = i18n("zlb_manage.invalid_image");
    } finally {
      this.busy = false;
    }
  }

  @action
  saveCover(remove) {
    return this.save(
      "cover",
      remove ? { remove: true } : { cover_secret: this.preview.split(",")[1] }
    );
  }

  async save(path, payload) {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.error = this.result = null;
    try {
      const saved = await communityRequest(this.base + "/" + path, payload);
      if (path === "membership") {
        this.result = i18n("zlb_manage.done", { username: this.username });
        this.username = this.reason = "";
        this.confirmed = false;
        this.operation = undefined;
        this.data = await ajax("/zlb-community/" + this.base + ".json");
        this.operation = this.memberOperations[0]?.id;
        if (!this.operation) {
          this.tab = "categories";
        }
      } else {
        if (path === "category" && !payload.target_id && saved?.id) {
          this.appEvents.trigger(
            "wiblio:subcategory-created",
            this.args.model.id
          );
        }
        window.location.reload();
      }
    } catch (error) {
      this.error = extractError(error);
    } finally {
      this.busy = false;
    }
  }

  <template>
    <DModal
      class="w-manager"
      @closeModal={{@closeModal}}
      @title={{i18n "zlb_manage.title"}}
    >
      <:body>
        <div class="w-manager__tabs">
          <DButton
            class={{if (eq this.tab "categories") "btn-primary" "btn-flat"}}
            @action={{fn this.switchTab "categories"}}
            @label="zlb_manage.categories"
          />
          <DButton
            class={{if (eq this.tab "cover") "btn-primary" "btn-flat"}}
            @action={{fn this.switchTab "cover"}}
            @label="zlb_manage.cover"
          />
          {{#if this.memberOperations.length}}
            <DButton
              class={{if (eq this.tab "members") "btn-primary" "btn-flat"}}
              data-tab="members"
              @action={{fn this.switchTab "members"}}
              @label="zlb_manage.members"
            />
          {{/if}}
          {{#if this.siteSettings.enable_emoji}}
            <DButton
              class={{if (eq this.tab "emojis") "btn-primary" "btn-flat"}}
              data-tab="emojis"
              @action={{fn this.switchTab "emojis"}}
              @label="wiblio_emojis.tab"
            />
          {{/if}}
        </div>
        <div class="w-manager__fields">
          {{#if (eq this.tab "categories")}}
            <CommunitySelect
              @content={{this.categoryChoices}}
              @hint={{this.subcategoryUsage}}
              @label="zlb_manage.category"
              @onChange={{this.changeCategory}}
              @value={{this.selectedId}}
            />
            <div class="w-manager__row w-manager__row--category">
              <div class="w-manager__field w-manager__name">
                <label for="zlb-category-name">{{i18n "category.name"}}</label>
                <CommunityCategoryStyle
                  @color={{this.color}}
                  @onChange={{this.selectStyle}}
                  @symbol={{this.symbol}}
                  @type={{this.styleType}}
                >
                  <Input
                    id="zlb-category-name"
                    maxlength="50"
                    @type="text"
                    @value={{this.name}}
                  />
                </CommunityCategoryStyle>
              </div>
              <div class="w-manager__field">
                <label for="w-category-color">{{i18n
                    "zlb_manage.color"
                  }}</label>
                {{#if DColorInput}}
                  <DColorInput
                    id="w-category-color"
                    aria-invalid={{not this.validColor}}
                    aria-describedby={{unless
                      this.validColor
                      "w-category-color-error"
                    }}
                    @hashPrefix={{true}}
                    @onChange={{this.changeColor}}
                    @value={{this.color}}
                  />
                {{else}}
                  <Input
                    id="w-category-color"
                    aria-invalid={{not this.validColor}}
                    aria-describedby={{unless
                      this.validColor
                      "w-category-color-error"
                    }}
                    maxlength="6"
                    @type="text"
                    @value={{this.color}}
                  />
                {{/if}}
                {{#unless this.validColor}}
                  <small id="w-category-color-error">{{i18n
                      "zlb_manage.color_hint"
                    }}</small>
                {{/unless}}
              </div>
            </div>
            {{#unless this.selected}}
              <label class="w-manager__check"><Input
                  @checked={{this.privateChild}}
                  @type="checkbox"
                />{{i18n "zlb_manage.private"}}</label>
              <small>{{if
                  this.privateChild
                  (i18n "zlb_manage.private_hint")
                  (i18n "zlb_manage.shared_hint")
                }}</small>
            {{/unless}}
            <DButton
              class="btn-primary"
              @action={{this.saveCategory}}
              @disabled={{or this.busy (not this.name) (not this.validColor)}}
              @icon={{if this.selected "check" "plus"}}
              @label={{if this.selected "zlb_manage.save" "zlb_manage.create"}}
            />
          {{else if (eq this.tab "emojis")}}
            <CommunityEmojiManagement @rootId={{@model.id}} />
          {{else if (eq this.tab "cover")}}
            <div class="w-manager__field">
              <DPickFilesButton
                @acceptedFileTypesString="JPEG, PNG, WebP"
                @acceptedFormatsOverride="image/jpeg,image/png,image/webp"
                @allowMultiple={{false}}
                @fileInputDisabled={{this.busy}}
                @icon="image"
                @label={{if
                  (or this.preview @model.cover)
                  "zlb_manage.replace_file"
                  "zlb_manage.pick_file"
                }}
                @onFilesPicked={{this.readImage}}
                @showButton={{true}}
              />
              <small>{{i18n "zlb_manage.file"}}</small>
            </div>
            {{#if this.preview}}
              <img alt={{i18n "zlb_manage.preview"}} src={{this.preview}} />
            {{else if @model.cover}}
              <img alt={{i18n "zlb_manage.cover"}} src={{@model.cover}} />
            {{/if}}
            <div class="w-manager__row">
              <DButton
                class="btn-primary"
                @action={{fn this.saveCover false}}
                @disabled={{or this.busy (not this.preview)}}
                @label="zlb_manage.save"
              />
              {{#if this.data.custom_cover}}
                <DButton
                  class="btn-flat"
                  @action={{fn this.saveCover true}}
                  @disabled={{this.busy}}
                  @label="zlb_manage.restore"
                />
              {{/if}}
            </div>
          {{else}}
            <label>{{i18n "zlb_manage.username"}}
              <input
                autocomplete="off"
                type="text"
                value={{this.username}}
                {{on "input" this.changeUsername}}
              />
            </label>
            <CommunitySelect
              @content={{this.memberOperations}}
              @label="zlb_manage.operation"
              @onChange={{this.chooseOperation}}
              @value={{this.operation}}
            />
            {{#if this.needsReason}}
              <label>{{i18n "zlb_manage.reason"}}<Input
                  maxlength="300"
                  @type="text"
                  @value={{this.reason}}
                /></label>
            {{/if}}
            {{#if (eq this.operation "invite")}}
              <small>{{i18n "zlb_manage.invite_hint"}}</small>
            {{else}}
              <small>{{i18n "zlb_manage.impact"}}</small>
              <label class="w-manager__check"><Input
                  @checked={{this.confirmed}}
                  @type="checkbox"
                />{{i18n "zlb_manage.confirm"}}</label>
            {{/if}}
            <DButton
              class="btn-primary"
              @action={{this.updateMember}}
              @disabled={{not this.canSubmitMember}}
              @label="zlb_manage.apply"
            />
            {{#if this.data.blocks.length}}
              <strong>{{i18n "zlb_manage.blocks"}}</strong>
              {{#each this.data.blocks as |block|}}
                <div class="w-manager__block">
                  <strong>{{block.username}}</strong>
                  ·
                  {{if
                    (eq block.scope "all")
                    (i18n "zlb_manage.global")
                    block.community
                  }}
                  <div>{{block.reason}}</div>
                </div>
              {{/each}}
            {{/if}}
          {{/if}}
          {{#if this.error}}<div
              class="alert alert-error"
              role="alert"
            >{{this.error}}
              <PluginOutlet
                @name="wiblio-management-help"
                @outletArgs={{lazyHash tab=this.tab error=true}}
              />
            </div>{{/if}}
          {{#if this.result}}<div
              class="alert alert-success"
              role="status"
            >{{this.result}}</div>{{/if}}
        </div>
        {{#unless (eq this.tab "emojis")}}
          <PluginOutlet
            @name="wiblio-management-help"
            @outletArgs={{lazyHash
              tab=this.tab
              isNew=(not this.selected)
              named=this.name.length
              restricted=this.privateChild
              limited=this.subcategoryLimitReached
              limit=this.data.subcategory_limit
            }}
          />
        {{/unless}}
      </:body>
    </DModal>
  </template>
}
