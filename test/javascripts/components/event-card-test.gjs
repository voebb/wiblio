import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import sinon from "sinon";
import Category from "discourse/models/category";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import EventCard from "../discourse/components/event-card";

module("ZLB Community | Component | event-card", function (hooks) {
  setupRenderingTest(hooks);

  hooks.afterEach(function () {
    sinon.restore();
  });
});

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
      chat_enabled: true,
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
      chat_enabled: true,
    };
    await render(<template><EventCard @event={{event}} /></template>);

    assert
      .dom(".qa-event-card-datetime")
      .hasText(
        "April 29, 2026 2:30 PM – May 1, 2026 4:30 PM",
        "displays the event datetime"
      );
    assert
      .dom(".zlb-community-card__button")
      .doesNotExist("doesn't show the chat join button");
  });

  test("when the event has a community category", async function (assert) {
    const fakeCategory = {
      id: 42,
      parent_category_id: null,
      custom_fields: {
        zlb_community_community_group_id: "99",
      },
    };
    sinon.stub(Category, "findById").returns(fakeCategory);
    const event = {
      name: "My Event",
      id: 333,
      category_id: 42,
      chat_enabled: true,
    };
    await render(<template><EventCard @event={{event}} /></template>);

    assert
      .dom(".zlb-community-card__button")
      .hasText("Go to Lobby", "displays the chat join button");
    assert
      .dom(".qa-go-to-lobby")
      .hasAttribute("href", /\/zlb-community\/c\/42\/event\/333\/lobby$/);
  });

  test("when the event has a community category but no chat enabled", async function (assert) {
    const fakeCategory = {
      id: 42,
      parent_category_id: null,
      custom_fields: {
        zlb_community_community_group_id: "99",
      },
    };
    sinon.stub(Category, "findById").returns(fakeCategory);
    const event = {
      name: "My Event",
      id: 333,
      category_id: 42,
      chat_enabled: false,
    };
    await render(<template><EventCard @event={{event}} /></template>);

    assert
      .dom(".zlb-community-card__button")
      .doesNotExist("doesn't show the chat join button");
  });

  test("when the event has a community subcategory", async function (assert) {
    sinon.stub(Category, "findById").callsFake((id) => {
      if (id === 42) {
        return {
          id: 42,
          parent_category_id: null,
          custom_fields: {
            zlb_community_community_group_id: "99",
          },
        };
      } else if (id === 100) {
        return {
          id: 100,
          parent_category_id: 42,
          custom_fields: {},
        };
      }
      return undefined;
    });
    const event = {
      name: "My Event",
      id: 333,
      category_id: 100,
      chat_enabled: true,
    };
    await render(<template><EventCard @event={{event}} /></template>);

    assert
      .dom(".zlb-community-card__button")
      .hasText("Go to Lobby", "displays the chat join button");
    assert
      .dom(".qa-go-to-lobby")
      .hasAttribute("href", /\/zlb-community\/c\/42\/event\/333\/lobby$/);
  });
});
