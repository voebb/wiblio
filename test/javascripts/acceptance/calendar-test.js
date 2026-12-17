import { click, visit, waitFor } from "@ember/test-helpers";
import { test } from "qunit";
import {
  acceptance,
  updateCurrentUser,
} from "discourse/tests/helpers/qunit-helpers";

acceptance("Wiblio Community | Calendar", function (needs) {
  needs.user({ category_moderation_category_ids: [7] });
  needs.settings({ zlb_community_enabled: true });

  let lastEventsParams;

  needs.pretender((server, helper) => {
    server.get("/zlb-community/c/7/review-status.json", () =>
      helper.response({
        review: {
          can_open: true,
          queues: [{ category_id: 7, pending_count: 3 }],
        },
      })
    );

    server.get("/zlb-community/c/7/calendar.json", () =>
      helper.response({ category: { id: 7, name: "Test Community" } })
    );

    server.get("/discourse-post-event/events", (request) => {
      lastEventsParams = request.queryParams;
      return helper.response({ events: [] });
    });
  });

  test("loads the current community review count outside the dashboard", async function (assert) {
    await visit("/zlb-community/c/7/calendar");
    const service = this.container.lookup("service:community-category-service");
    assert.deepEqual(service.reviewQueues, [
      { category_id: 7, pending_count: 3 },
    ]);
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

  test("does not show a create event button without permission", async function (assert) {
    await visit("/zlb-community/c/7/calendar");

    assert
      .dom(".fc-createEvent-button")
      .doesNotExist("hides the create event button");
  });

  test("shows a create event button and opens the composer when the user can create events", async function (assert) {
    updateCurrentUser({
      can_create_discourse_post_event: true,
      can_create_topic: true,
    });

    await visit("/zlb-community/c/7/calendar");

    assert
      .dom(".fc-createEvent-button")
      .exists("shows the create event button");

    await click(".fc-createEvent-button");
    await waitFor(".d-editor-input");

    assert
      .dom(".d-editor-input")
      .hasValue(
        /^\[event start="\d{4}-\d{2}-\d{2} 09:00" status="public" timezone="[^"]+" end="\d{4}-\d{2}-\d{2} 10:00" allDay=true\]\n\[\/event\]\n$/,
        "opens the composer with an all-day event starting today at 9am"
      );
  });
});
