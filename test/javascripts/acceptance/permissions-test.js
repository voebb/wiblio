import { click, fillIn, visit, waitUntil } from "@ember/test-helpers";
import { test } from "qunit";
import pretender, { response } from "discourse/tests/helpers/create-pretender";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";
import selectKit from "discourse/tests/helpers/select-kit-helper";

const path = "/admin/plugins/wiblio/permissions";
const panel = ".w-permissions";
const check = panel + " .btn-primary";

async function chooseMember() {
  const account = selectKit(panel + " .user-chooser");
  await account.expand();
  await account.fillInFilter("sam");
  await account.selectRowByValue("sam");
}

async function choose(field, value) {
  const select = selectKit(panel + " .w-permissions__" + field);
  await select.expand();
  await select.selectRowByValue(value);
}

acceptance("Wiblio | Permission inspection", function (needs) {
  needs.user({ admin: true });
  needs.settings({ zlb_community_enabled: true });
  let communities;
  let request;
  needs.hooks.beforeEach(() => {
    request = undefined;
    communities = [
      { id: 8, name: "Library", children: [{ id: 11, name: "Studio" }] },
      { id: 9, name: "Music", children: [] },
    ];
    pretender.get("/admin/plugins/wiblio.json", () =>
      response({
        id: "wiblio",
        name: "wiblio",
        humanized_name: "Wiblio",
        enabled: true,
        enabled_setting: "zlb_community_enabled",
        has_settings: true,
        admin_route: { use_new_show_route: true, location: "wiblio" },
      })
    );
    pretender.get("/u/search/users", () =>
      response({ users: [{ username: "sam", name: "Sam" }] })
    );
    pretender.get(path + ".json", () =>
      response({
        actions: [
          { id: "community.manage", scope: "community" },
          { id: "category.edit", scope: "category" },
          { id: "handout.read", scope: "post" },
        ],
        communities,
      })
    );
    pretender.post(path + ".json", (req) => {
      request = JSON.parse(req.requestBody);
      return response({
        decision: "denied",
        management: "category",
        path: "/c/library/studio/edit",
      });
    });
  });

  test("checks a child and clears its result and selection on a community change", async function (assert) {
    await visit(path);
    assert.dom(check).isDisabled();
    await chooseMember();
    await choose("action", "category.edit");
    await choose("category", 11);
    await click(check);
    assert.deepEqual(request, {
      username: "sam",
      category_id: 8,
      child_id: 11,
      permission: "category.edit",
    });
    assert.dom(".w-permissions__decision").hasText("Missing responsibility");
    assert
      .dom(".w-permissions__result a")
      .hasAttribute("href", "/c/library/studio/edit");
    await choose("community", 9);
    assert.dom(".w-permissions__result").doesNotExist();
    assert.dom(".w-permissions__category").doesNotExist();
    await click(check);
    assert.deepEqual(request, {
      username: "sam",
      category_id: 9,
      permission: "category.edit",
    });
  });

  test("requires an exact post id and clears old results on input", async function (assert) {
    await visit(path);
    await chooseMember();
    await choose("action", "handout.read");
    assert.dom(check).isDisabled();
    await fillIn(panel + " input[type=number]", "91");
    await click(check);
    assert.strictEqual(request.target_id, "91");
    await fillIn(panel + " input[type=number]", "92");
    assert.dom(".w-permissions__result").doesNotExist();
  });

  test("links to the original when a readable post has no handout", async function (assert) {
    pretender.post(path + ".json", () =>
      response({
        decision: "denied",
        reason: "no_handout",
        management: "post",
        path: "/p/91",
      })
    );
    await visit(path);
    await chooseMember();
    await choose("action", "handout.read");
    await fillIn(panel + " input[type=number]", "91");
    await click(check);
    assert.dom(".w-permissions__decision").hasText("No handout attached");
    assert
      .dom(".w-permissions__result a")
      .hasText("Open original post")
      .hasAttribute("href", "/p/91");
  });

  test("ignores an answer for an earlier post while editing the ID", async function (assert) {
    let delayed;
    pretender.post(
      path + ".json",
      (req) => {
        delayed = req;
        return response({
          decision: "allowed",
          management: "category",
          path: "/c/library/edit",
        });
      },
      true
    );
    await visit(path);
    await chooseMember();
    await choose("action", "handout.read");
    const idField = panel + " input[type=number]";
    await fillIn(idField, "81");
    const pending = click(check);
    await waitUntil(() => delayed);
    const changed = fillIn(idField, "82");
    await waitUntil(() => document.querySelector(idField).value === "82");
    pretender.resolve(delayed);
    await Promise.all([pending, changed]);
    assert.dom(".w-permissions__result").doesNotExist();
    assert.dom(check).isEnabled();
  });

  test("reports a missing target and permits a retry without retaining the prior result", async function (assert) {
    await visit(path);
    await chooseMember();
    await click(check);
    assert.dom(".w-permissions__result").exists();
    pretender.post(path + ".json", () =>
      response(404, { errors: ["private test detail"] })
    );
    await click(check);
    assert.dom(".w-permissions__error").exists();
    assert
      .dom(".w-permissions__error")
      .doesNotIncludeText("private test detail");
    assert.dom(".w-permissions__result").doesNotExist();
    assert.dom(check).isEnabled();
  });

  test("shows the empty state without offering an inspection", async function (assert) {
    communities = [];
    await visit(path);
    assert.dom(".w-permissions__empty").exists();
    assert.dom(check).doesNotExist();
  });
});
