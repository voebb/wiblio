import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import Form from "discourse/components/form";
import { extractError } from "discourse/lib/ajax-error";
import { not, or } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import DPickFilesButton from "discourse/ui-kit/d-pick-files-button";
import dLoadingSpinner from "discourse/ui-kit/helpers/d-loading-spinner";
import { i18n } from "discourse-i18n";

export default class CommunityEmojiManagement extends Component {
  @service communityEmojis;
  @service dialog;

  @tracked busy = false;
  @tracked error;
  @tracked preview;
  @tracked result;

  #form;

  constructor() {
    super(...arguments);
    if (this.catalog?.error) {
      this.catalog.refresh(true);
    }
  }

  get catalog() {
    return this.communityEmojis.forRoot(this.args.rootId);
  }

  @action
  registerForm(api) {
    this.#form = api;
  }

  @action
  async pick(files) {
    this.preview = this.error = this.result = null;
    const file = files[0];
    if (
      !file ||
      !["image/png", "image/jpeg", "image/webp"].includes(file.type) ||
      file.size > 2 * 1024 * 1024
    ) {
      this.error = i18n("wiblio_emojis.invalid_image");
      return;
    }

    this.busy = true;
    let bitmap;
    try {
      bitmap = await createImageBitmap(file);
      const canvas = document.createElement("canvas");
      const side = Math.max(bitmap.width, bitmap.height);
      canvas.width = canvas.height = Math.min(128, side);
      const scale = canvas.width / side;
      const width = bitmap.width * scale;
      const height = bitmap.height * scale;
      canvas
        .getContext("2d")
        .drawImage(
          bitmap,
          (canvas.width - width) / 2,
          (canvas.height - height) / 2,
          width,
          height
        );
      this.preview = canvas.toDataURL("image/png");
    } catch {
      this.error = i18n("wiblio_emojis.invalid_image");
    } finally {
      bitmap?.close();
      this.busy = false;
    }
  }

  @action
  async upload({ name }) {
    if (this.busy || !this.preview) {
      return;
    }
    this.error = this.result = null;
    name = name?.trim().toLowerCase();
    if (!name || !/^[a-z0-9][a-z0-9_-]{0,31}$/.test(name)) {
      this.error = i18n("wiblio_emojis.name_hint");
      return;
    }

    this.busy = true;
    try {
      await this.catalog.add(name, this.preview.split(",")[1]);
      this.preview = null;
      this.result = i18n("wiblio_emojis.added", { name });
      await this.#form.reset();
    } catch (error) {
      this.error = extractError(error);
    } finally {
      this.busy = false;
    }
  }

  @action
  remove(emoji) {
    this.dialog.deleteConfirm({
      message: i18n("wiblio_emojis.confirm", { name: emoji.name }),
      didConfirm: async () => {
        this.busy = true;
        this.error = this.result = null;
        try {
          await this.catalog.remove(emoji.id);
          this.result = i18n("wiblio_emojis.removed", { name: emoji.name });
        } catch (error) {
          this.error = extractError(error);
        } finally {
          this.busy = false;
        }
      },
    });
  }

  <template>
    <div class="w-emoji-manager">
      {{#if this.catalog.error}}
        <div class="alert alert-error" role="alert">{{i18n
            "wiblio_emojis.load_failed"
          }}</div>
      {{else if this.catalog.limit}}
        <p>{{i18n "wiblio_emojis.help"}}</p>
        {{#unless this.catalog.full}}
          <Form
            @commitOnSubmit={{false}}
            @onRegisterApi={{this.registerForm}}
            @onSubmit={{this.upload}}
            as |form|
          >
            <form.Field
              @description={{i18n "wiblio_emojis.name_hint"}}
              @name="name"
              @title={{i18n "wiblio_emojis.name"}}
              @type="input"
              @validation="required"
              as |field|
            >
              <field.Control autocomplete="off" maxlength="32" />
            </form.Field>
            <div class="w-manager__row">
              <DPickFilesButton
                @acceptedFileTypesString="PNG, JPEG, WebP"
                @acceptedFormatsOverride="image/png,image/jpeg,image/webp"
                @allowMultiple={{false}}
                @fileInputDisabled={{this.busy}}
                @icon="image"
                @label="zlb_manage.pick_file"
                @onFilesPicked={{this.pick}}
                @showButton={{true}}
              />
              {{#if this.preview}}
                <img
                  alt={{i18n "wiblio_emojis.preview"}}
                  height="48"
                  src={{this.preview}}
                  width="48"
                />
              {{/if}}
              <small>{{i18n "wiblio_emojis.file"}}</small>
            </div>
            <form.Submit
              @disabled={{or this.busy (not this.preview)}}
              @label="wiblio_emojis.upload"
            />
          </Form>
        {{/unless}}

        {{#if this.error}}
          <div class="alert alert-error" role="alert">{{this.error}}</div>
        {{/if}}
        {{#if this.result}}
          <div class="alert alert-success" role="status">{{this.result}}</div>
        {{/if}}
        <strong>{{i18n
            "wiblio_emojis.usage"
            used=this.catalog.emojis.length
            limit=this.catalog.limit
          }}</strong>
        {{#each this.catalog.emojis key="id" as |emoji|}}
          <div class="w-emoji-manager__item">
            <img alt="" height="32" src={{emoji.url}} width="32" />
            <code>{{emoji.code}}</code>
            <DButton
              class="btn-flat btn-danger"
              @action={{fn this.remove emoji}}
              @disabled={{this.busy}}
              @icon="trash-can"
              @translatedTitle={{i18n "wiblio_emojis.remove" name=emoji.name}}
            />
          </div>
        {{/each}}
      {{else}}
        {{dLoadingSpinner size="small"}}
      {{/if}}
    </div>
  </template>
}
