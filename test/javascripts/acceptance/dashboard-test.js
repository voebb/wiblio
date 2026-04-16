import { visit } from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

acceptance("ZLB Community | Dashboard", function (needs) {
  needs.user();
  needs.settings({ zlb_community_enabled: true });
  needs.pretender((server, helper) => {
    server.get("/zlb-community/c/7/dashboard.json", () => {
      return helper.response({
        category: { id: 7, name: "Test Community" },
      });
    });
  });

  test("renders the dashboard header with category name", async function (assert) {
    await visit("/zlb-community/c/7/dashboard");
    assert.dom("h1").hasText("Test Community");
  });
});
