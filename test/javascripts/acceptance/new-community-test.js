import { click, currentURL, fillIn, visit } from "@ember/test-helpers";
import { test } from "qunit";
import sinon from "sinon";
import DiscourseURL from "discourse/lib/url";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

const path = "/zlb-community/new-community";

acceptance("Wiblio Community | Create a community", function (needs) {
  needs.settings({ zlb_community_enabled: true });
  needs.user({ can_create_zlb_community: true });
  needs.pretender((server, helper) => {
    server.post(path + ".json", (request) => {
      const { name } = JSON.parse(request.requestBody);
      if (name === "Existing community") {
        return helper.response(422, {
          errors: ["A community with that name already exists."],
        });
      }
      return helper.response(201, {
        category_id: name === "Reading room" ? 42 : 0,
      });
    });
  });

  test("opens the form from the sidebar and redirects to the newly created dashboard", async function (assert) {
    const redirect = sinon.stub(DiscourseURL, "redirectAbsolute");
    try {
      await visit("/latest");
      assert.dom(".w-community-create-link").exists({ count: 1 });
      assert
        .dom(".sidebar-footer-actions .w-community-create-link")
        .doesNotExist();
      await click(".w-community-create-link");
      assert.strictEqual(currentURL(), path);

      assert.dom("label[for=zlb-community-name]").exists();
      assert.dom(".w-community-create form button").isDisabled();
      await fillIn("#zlb-community-name", "  Reading room  ");
      await click(".w-community-create form button");
      assert.true(redirect.calledOnce);
      assert.true(
        redirect.firstCall.args[0].endsWith("/zlb-community/c/42/dashboard")
      );
    } finally {
      redirect.restore();
    }
  });

  test("shows the server error inline and preserves the name for correction", async function (assert) {
    await visit(path);
    await fillIn("#zlb-community-name", "Existing community");
    await click(".w-community-create form button");
    assert.strictEqual(currentURL(), path);
    assert
      .dom(".w-community-create [role=alert]")
      .includesText("A community with that name already exists.");
    assert.dom("#zlb-community-name").hasValue("Existing community");
    assert.dom(".w-community-create form button").isNotDisabled();
  });
});

acceptance("Wiblio Community | Creation access", function (needs) {
  needs.settings({ zlb_community_enabled: true });
  needs.user({ can_create_zlb_community: false });

  test("hides the sidebar action and prevents an unauthorized client route visit", async function (assert) {
    await visit("/latest");
    assert.dom(".w-community-create-link").doesNotExist();
    await visit(path);
    assert.strictEqual(currentURL(), "/404");
    assert.dom(".w-community-create").doesNotExist();
  });
});
