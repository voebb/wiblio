import { visit } from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

acceptance("ZLB Community | Calendar", function (needs) {
  needs.user();

  let lastEventsParams;

  needs.pretender((server, helper) => {
    server.get("/zlb-community/c/7/calendar.json", () =>
      helper.response({ category: { id: 7, name: "Test Community" } })
    );

    server.get("/discourse-post-event/events", (request) => {
      lastEventsParams = request.queryParams;
      return helper.response({ events: [] });
    });
  });

  test("fetches events with correct params", async function (assert) {
    await visit("/zlb-community/c/7/calendar");

    assert.strictEqual(lastEventsParams.category_id, "7");
    assert.strictEqual(lastEventsParams.include_subcategories, "true");
    assert.strictEqual(lastEventsParams.include_ongoing, "true");
  });

  test("renders the calendar with title", async function (assert) {
    await visit("/zlb-community/c/7/calendar");
    assert.dom("h1").hasText("Calendar");
    assert.dom(".fc").exists();
  });
});
