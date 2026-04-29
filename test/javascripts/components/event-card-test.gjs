import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import EventCard from "../discourse/components/event-card";

module("ZLB Community | Component | event-card", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    moment.tz.setDefault("UTC");
  });

  hooks.afterEach(function () {
    moment.tz.setDefault();
  });

  test("renders the event details", async function (assert) {
    const event = {
      name: "My Event",
      starts_at: "2026-04-29T14:30:00.00Z",
      ends_at: "2026-04-29T16:30:00.00Z",
    };
    await render(<template><EventCard @event={{event}} /></template>);

    assert
      .dom(".zlb-community-card--event__title")
      .hasText("My Event", "displays the title");

    assert
      .dom(".qa-event-card-datetime")
      .hasText(
        "April 29, 2026 2:30 PM – 4:30 PM",
        "displays the event datetime"
      );

    assert
      .dom(".zlb-community-card__button")
      .doesNotExist("doesn't show the chat join button");
  });

  test("renders the event start and end date when the event spans multiple days", async function (assert) {
    const event = {
      name: "My Event",
      starts_at: "2026-04-29T14:30:00.00Z",
      ends_at: "2026-05-01T16:30:00.00Z",
    };
    await render(<template><EventCard @event={{event}} /></template>);

    assert
      .dom(".qa-event-card-datetime")
      .hasText(
        "April 29, 2026 2:30 PM – May 1, 2026 4:30 PM",
        "displays the event datetime"
      );
  });

  test("when the event has a chat channel url", async function (assert) {
    const event = {
      name: "My Event",
      chat_channel_url: "https://zlb-community.com/chat/join",
    };
    await render(<template><EventCard @event={{event}} /></template>);

    assert
      .dom(".zlb-community-card__button")
      .hasText("Go to Lobby", "displays the chat join button");
  });
});
