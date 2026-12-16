import { visit } from "@ember/test-helpers";
import { test } from "qunit";
import {
  applyBehaviorTransformer,
  applyValueTransformer,
} from "discourse/lib/transformer";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

acceptance("Wiblio | Forum navigation and assignments", function (needs) {
  needs.settings({ zlb_community_enabled: true, assign_enabled: true });
  needs.user({ admin: true });

  test("back to forum skips a previous AI conversation", async function (assert) {
    await visit("/latest");
    const history = this.container.lookup("service:route-history");
    await visit("/admin");
    history.addToHistory("/discourse-ai/ai-bot/conversations");
    await visit("/admin/users/list/active");
    assert
      .dom(".sidebar-sections__back-to-forum")
      .hasAttribute("href", "/latest");
  });

  test("full topic responses clear omitted assignments including suggestions", async function (assert) {
    await visit("/latest");
    const json = {
      details: {},
      assigned_to_group: { id: 5 },
      suggested_topics: [{ id: 7 }],
      related_topics: [{ id: 8, assignment_status: "busy" }],
    };
    const update = (payload) =>
      applyBehaviorTransformer("topic-update-from-json", () => payload, {
        json: payload,
      });
    assert.strictEqual(update(json), json);
    assert.strictEqual(json.assigned_to_user, null);
    assert.strictEqual(json.assigned_to_group.id, 5);
    assert.strictEqual(json.assignment_note, null);
    assert.strictEqual(json.suggested_topics[0].indirectly_assigned_to, null);
    assert.strictEqual(json.related_topics[0].assignment_status, "busy");
    assert.deepEqual(update({ view_hidden: true }), { view_hidden: true });
  });

  test("list refresh clears stale fields but keeps current assignments", async function (assert) {
    await visit("/latest");
    const store = this.container.lookup("service:store");
    const topic = store.createRecord("topic", {
      id: 9099,
      assignment_note: "old",
      assigned_to_group: { id: 7 },
      assignment_status: "open",
    });
    const result = {
      topic_list: { topics: [{ id: topic.id, assigned_to_group: { id: 7 } }] },
    };
    const topics = applyValueTransformer("topic-list-topics-from", [topic], {
      result,
      store,
    });
    assert.strictEqual(topics[0], topic);
    assert.strictEqual(topic.assignment_note, null);
    assert.strictEqual(topic.assignment_status, null);
    assert.strictEqual(topic.assigned_to_group.id, 7);
  });
});
