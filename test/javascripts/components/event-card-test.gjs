import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import EventCard from "discourse/plugins/zlb-community/discourse/components/event-card";

const EVENT = {
  name: "Test Event",
  starts_at: new Date(Date.now() + 30 * 60 * 1000).toISOString(),
  ends_at: new Date(Date.now() + 2 * 60 * 60 * 1000).toISOString(),
};

module("Unit | Component | <EventCard />", function (hooks) {
  setupRenderingTest(hooks);

  test("renders the event name and times", async function (assert) {
    await render(<template><EventCard @event={{EVENT}} /></template>);
    assert.dom(".zlb-community-event-card h3").hasText(EVENT.name);
    assert.dom(".zlb-community-event-card time").exists();
  });

  test("shows the chat channel link when present", async function (assert) {
    const event = { ...EVENT, chat_channel_url: "/chat/c/my-channel/1" };
    await render(<template><EventCard @event={{event}} /></template>);
    assert.dom(".zlb-community-event-card a.btn-primary").exists();
  });

  test("does not show the chat channel link when absent", async function (assert) {
    await render(<template><EventCard @event={{EVENT}} /></template>);
    assert.dom(".zlb-community-event-card a.btn-primary").doesNotExist();
  });
});
