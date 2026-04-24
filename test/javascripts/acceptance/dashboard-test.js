import { visit } from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

acceptance("ZLB Community | Dashboard", function (needs) {
  needs.user();
  needs.settings({ zlb_community_enabled: true });
  needs.pretender((server, helper) => {
    server.get("/zlb-community/c/7/dashboard.json", () => {
      return helper.response({
        community: { name: "Test Community", category_id: 7 },
      });
    });
  });

  test("renders the dashboard header with community name", async function (assert) {
    await visit("/zlb-community/c/7/dashboard");
    assert.dom("h1").hasText("Test Community");
  });
});
