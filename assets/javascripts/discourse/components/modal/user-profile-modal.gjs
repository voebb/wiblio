import Component from "@glimmer/component";
import { cached, tracked } from "@glimmer/tracking";
import { action, set } from "@ember/object";
import { service } from "@ember/service";
import AvatarUploader from "discourse/components/avatar-uploader";
import DButton from "discourse/components/d-button";
import DModal from "discourse/components/d-modal";
import Form from "discourse/components/form";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { i18n } from "discourse-i18n";
import UserPill from "../user-pill";

export default class UserProfileModal extends Component {
  @service currentUser;
  @service appEvents;

  @tracked previewName = this.currentUser.name ?? "";
  @tracked previewAvatarTemplate = this.currentUser.avatar_template;
  @tracked uploadedAvatarId = null;

  #formApi;

  constructor(owner, args) {
    super(owner, args);
    this.appEvents.on(
      "upload-mixin:avatar-uploader:upload-success",
      this,
      this.#onAvatarUploadSuccess
    );
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.appEvents.off(
      "upload-mixin:avatar-uploader:upload-success",
      this,
      this.#onAvatarUploadSuccess
    );
  }

  #onAvatarUploadSuccess(fileName, upload) {
    this.uploadedAvatarId = upload.id;
    this.previewAvatarTemplate = upload.url;
  }

  @cached
  get data() {
    return { name: this.currentUser.name ?? "" };
  }

  get previewUser() {
    return {
      username: this.currentUser.username,
      name: this.previewName,
      avatar_template: this.previewAvatarTemplate,
    };
  }

  @action
  registerApi(api) {
    this.#formApi = api;
  }

  @action
  onNameChange(value, { set: formSet, name }) {
    this.previewName = value;
    formSet(name, value);
  }

  @action
  onAvatarUploaded() {
    // No-op to satisfy the component API.
  }

  @action
  async save({ name }) {
    try {
      if (this.uploadedAvatarId) {
        await this.currentUser.pickAvatar(this.uploadedAvatarId, "custom");
        set(this.currentUser, "avatar_template", this.previewAvatarTemplate);
      }

      set(this.currentUser, "name", name);
      await this.currentUser.save(["name"]);
      this.appEvents.trigger("zlb-community:profile-updated");
      this.args.closeModal();
    } catch (e) {
      popupAjaxError(e);
    }
  }

  @action
  submit() {
    this.#formApi.submit();
  }

  <template>
    <DModal
      @closeModal={{@closeModal}}
      @dismissable={{false}}
      @title={{i18n "zlb_community.user_profile.title"}}
      @bodyClass="zlb-community-stack"
      @inline={{@inline}}
      class="zlb-community-user-profile-modal"
    >
      <:body>
        <div class="rich-text">
          <p>{{i18n "zlb_community.user_profile.description"}}</p>
        </div>
        <div>
          <UserPill
            @user={{this.previewUser}}
            class="zlb-community-modal__user-pill"
          />
        </div>
        <Form
          @data={{this.data}}
          @onSubmit={{this.save}}
          @onRegisterApi={{this.registerApi}}
          class="zlb-community-modal__form"
          as |form|
        >
          <form.Field
            @name="name"
            @type="input"
            @title={{i18n "zlb_community.user_profile.name_label"}}
            @onSet={{this.onNameChange}}
            as |field|
          >
            <field.Control autofocus="autofocus" />
          </form.Field>
          <form.Container
            @title={{i18n "zlb_community.user_profile.avatar_label"}}
          >
            <AvatarUploader
              @user_id={{this.currentUser.id}}
              @uploadedAvatarTemplate={{this.currentUser.custom_avatar_template}}
              @uploadedAvatarId={{this.currentUser.custom_avatar_upload_id}}
              @done={{this.onAvatarUploaded}}
            />
          </form.Container>
        </Form>
      </:body>
      <:footer>
        <DButton
          @action={{@closeModal}}
          @label="cancel"
          class="btn-flat qa-cancel-profile"
        />
        <DButton
          @action={{this.submit}}
          @label="zlb_community.user_profile.save"
          class="btn-primary qa-save-profile"
        />
      </:footer>
    </DModal>
  </template>
}
