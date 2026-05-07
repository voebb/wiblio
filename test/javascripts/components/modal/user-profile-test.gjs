import { click, fillIn, render, waitFor } from "@ember/test-helpers";
import { module, test } from "qunit";
import sinon from "sinon";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import pretender, { response } from "discourse/tests/helpers/create-pretender";
import { createFile } from "discourse/tests/helpers/qunit-helpers";
import UserProfileModal from "../../discourse/components/modal/user-profile-modal";

function setupAvatarUpload(context) {
  pretender.post("/uploads.json", () => {
    context.currentUser.custom_avatar_upload_id = 123;
    context.currentUser.custom_avatar_template = "/uploads/avatar.png";
    return response({
      id: 123,
      url: "/uploads/avatar.png",
      width: 100,
      height: 100,
    });
  });
}

async function triggerAvatarUpload(context) {
  await context.container
    .lookup("service:app-events")
    .trigger("upload-mixin:avatar-uploader:add-files", [
      createFile("avatar.png"),
    ]);
  await waitFor(".zlb-community-user-pill img[src*='uploads']", {
    timeout: 5000,
  });
}

module("ZLB Community | Component | modal/user-profile", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    this.session.set("csrfToken", "test-csrf-token");
    this.currentUser.name = "Jenny Block";
    this.currentUser.username = "jennyblock";
    this.currentUser.id = 1;
    this.currentUser.avatar_template = "/letter_avatar/j/{size}.png";
    this.currentUser.save = sinon.stub().resolves();
    this.currentUser.pickAvatar = sinon.stub().resolves();
    this.closeModal = sinon.stub();
  });

  test("has a user pill as interactive preview for the form", async function (assert) {
    await render(
      <template>
        <UserProfileModal @inline={{true}} @closeModal={{this.closeModal}} />
      </template>
    );

    assert.dom("input[name='name']").hasValue("Jenny Block");
    assert.dom(".zlb-community-user-pill__name").hasText("Jenny Block");

    await fillIn("input[name='name']", "New Name");

    assert.dom(".zlb-community-user-pill__name").hasText("New Name");
  });

  test("cancel closes the modal without saving", async function (assert) {
    await render(
      <template>
        <UserProfileModal @inline={{true}} @closeModal={{this.closeModal}} />
      </template>
    );

    await click(".qa-cancel-profile");

    assert.true(this.closeModal.calledOnce);
    assert.true(this.currentUser.save.notCalled);
  });

  test("save persists the name and closes the modal", async function (assert) {
    await render(
      <template>
        <UserProfileModal @inline={{true}} @closeModal={{this.closeModal}} />
      </template>
    );

    await fillIn("input[name='name']", "New Name");
    await click(".qa-save-profile");

    assert.strictEqual(this.currentUser.name, "New Name");
    assert.true(this.currentUser.save.calledWith(["name"]));
    assert.true(this.closeModal.calledOnce);
  });

  test("shows uploaded avatar in preview but discards it on cancel", async function (assert) {
    setupAvatarUpload(this);

    await render(
      <template>
        <UserProfileModal @inline={{true}} @closeModal={{this.closeModal}} />
      </template>
    );

    assert
      .dom(".zlb-community-user-pill img")
      .hasAttribute("src", "/letter_avatar/j/48.png");

    assert.dom(".avatar-uploader__button").exists();

    await triggerAvatarUpload(this);

    assert
      .dom(".zlb-community-user-pill img")
      .hasAttribute("src", /uploads\/avatar/);

    await click(".qa-cancel-profile");

    assert.true(this.currentUser.pickAvatar.notCalled);
    assert.true(this.closeModal.calledOnce);
  });

  test("persists uploaded avatar on save", async function (assert) {
    setupAvatarUpload(this);

    await render(
      <template>
        <UserProfileModal @inline={{true}} @closeModal={{this.closeModal}} />
      </template>
    );

    await triggerAvatarUpload(this);

    await click(".qa-save-profile");

    assert.true(this.currentUser.pickAvatar.calledOnceWith(123, "custom"));
    assert.strictEqual(this.currentUser.avatar_template, "/uploads/avatar.png");
    assert.true(this.currentUser.save.calledOnce);
    assert.true(this.closeModal.calledOnce);
  });
});
