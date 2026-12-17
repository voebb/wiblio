import { click, settled, visit } from "@ember/test-helpers";
import { test } from "qunit";
import sinon from "sinon";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";
import CategoryCounts from "../discourse/components/category-counts.gjs";

acceptance("Wiblio Community | Dashboard", function (needs) {
  let canManage;
  let memberOperations;
  let review;
  let eventLobbies;
  needs.user();
  needs.hooks.beforeEach(() => {
    canManage = undefined;
    memberOperations = undefined;
    review = undefined;
    eventLobbies = [];
  });
  needs.settings({
    zlb_community_enabled: true,
    enable_emoji: true,
    discourse_events_enabled: true,
    discourse_post_event_enabled: true,
  });
  needs.site({
    categories: [
      { id: 7, name: "Test Community", slug: "test-community" },
      { id: 8, name: "Second Community", slug: "second-community" },
      {
        id: 10,
        name: "Discussion",
        slug: "discussion",
        parent_category_id: 7,
        post_count: 4,
      },
    ],
  });
  needs.pretender((server, helper) => {
    const emptyTopicListResponse = {
      users: [],
      primary_groups: [],
      topic_list: { topics: [] },
    };

    server.get(`/c/test-community/7/l/latest.json`, () => {
      return helper.response({
        ...emptyTopicListResponse,
        topic_list: {
          topics: [
            {
              id: 43,
              title: "A community topic",
              fancy_title: "A community topic",
              slug: "a-community-topic",
              posts_count: 1,
              reply_count: 0,
              like_count: 0,
              views: 0,
              bumped_at: "2024-01-02T00:00:00.000Z",
              created_at: "2024-01-02T00:00:00.000Z",
              posters: [],
            },
          ],
        },
      });
    });
    server.get(`/c/test-community/7/l/hot.json`, () => {
      return helper.response(emptyTopicListResponse);
    });
    server.get(`/c/second-community/8/l/latest.json`, () => {
      return helper.response(emptyTopicListResponse);
    });
    server.get(`/c/second-community/8/l/hot.json`, () => {
      return helper.response(emptyTopicListResponse);
    });

    server.get("/zlb-community/c/7/management.json", () =>
      helper.response({
        categories: [
          {
            id: 7,
            name: "Test Community",
            color: "009999",
            style_type: "square",
          },
        ],
        subcategory_limit: 9,
        subcategory_count: 0,
        member_operations: memberOperations,
        blocks: [],
      })
    );

    server.get("/zlb-community/c/7/dashboard.json", () => {
      return helper.response({
        community: {
          can_manage: canManage,
          review,
          event_lobbies: eventLobbies,
          name: "Test Community",
          category: { id: 7, slug: "test-community" },
        },
        subcategories: [{ id: 10 }],
        post_counts: { 10: 5 },
        pinned_topic_list: {
          topic_list: {
            topics: [
              {
                id: 42,
                title: "About Test Community",
                fancy_title: "About Test Community",
                slug: "about-test-community",
                posts_count: 1,
                reply_count: 0,
                like_count: 0,
                views: 0,
                bumped_at: "2024-01-01T00:00:00.000Z",
                created_at: "2024-01-01T00:00:00.000Z",
                posters: [],
              },
            ],
          },
          users: [],
          primary_groups: [],
        },
      });
    });

    server.get("/zlb-community/c/8/dashboard.json", () => {
      return helper.response({
        community: {
          name: "Second Community",
          category: { id: 8, slug: "second-community" },
        },
      });
    });

    server.get("/zlb-community/c/9/dashboard.json", () => {
      return helper.response({}, 500);
    });

    server.get("/discourse-post-event/events", (request) => {
      if (request.queryParams.category_id === "8") {
        return helper.response({ events: [] });
      }

      return helper.response({
        events: [
          {
            id: 123,
            name: "Game night",
            post: {
              id: 123,
              url: "/t/game-night/44/1",
              topic: { id: 44, title: "Game night" },
            },
            occurrences: [{ starts_at: "2024-01-02T20:00:00.000Z" }],
          },
        ],
      });
    });
  });

  test("keeps the active child queue scoped to its own dashboard", async function (assert) {
    review = {
      can_open: true,
      queues: [
        { category_id: 7, pending_count: 0 },
        { category_id: 10, pending_count: 2 },
      ],
    };
    const service = this.container.lookup("service:community-category-service");
    await visit("/zlb-community/c/7/dashboard");
    assert.deepEqual(service.reviewQueues, [review.queues[1]]);
    await visit("/zlb-community/c/8/dashboard");
    assert.deepEqual(service.reviewQueues, []);
    assert.false(service.showEmptyReview);
  });

  test("distinguishes an empty review role from a link to a native empty queue", async function (assert) {
    const service = this.container.lookup("service:community-category-service");
    const queue = { category_id: 7, pending_count: 0 };
    review = { can_open: false, queues: [queue] };
    await visit("/zlb-community/c/7/dashboard");
    assert.true(service.showEmptyReview);
    assert.deepEqual(service.reviewQueues, []);
    await visit("/zlb-community/c/8/dashboard");
    review = { can_open: true, queues: [queue] };
    await visit("/zlb-community/c/7/dashboard");
    assert.false(service.showEmptyReview);
    assert.deepEqual(service.reviewQueues, [queue]);
  });

  test("only offers management while the current dashboard grants it", async function (assert) {
    await visit("/zlb-community/c/7/dashboard");
    assert.dom(".w-manage-community").doesNotExist();
    canManage = true;
    await visit("/zlb-community/c/8/dashboard");
    assert.dom(".w-manage-community").doesNotExist();
    await visit("/zlb-community/c/7/dashboard");
    assert.dom(".w-manage-community").exists({ count: 1 });
    canManage = false;
    await visit("/zlb-community/c/8/dashboard");
    await visit("/zlb-community/c/7/dashboard");
    assert.dom(".w-manage-community").doesNotExist();
  });

  test("uses the current community's member operations, including the first permitted action", async function (assert) {
    canManage = true;
    memberOperations = ["unblock", "block_all"];
    await visit("/zlb-community/c/7/dashboard");
    await click(".w-manage-community");
    await click('.w-manager__tabs [data-tab="members"]');
    const select = ".w-manager__fields .select-kit";
    assert
      .dom(select + " .select-kit-header")
      .includesText("Lift community block");
    await click(select + " .select-kit-header");
    assert.dom('.select-kit-row[data-value="block_all"]').exists();
    assert.dom('.select-kit-row[data-value="invite"]').doesNotExist();
    assert.dom('.select-kit-row[data-value="ban"]').doesNotExist();
  });

  test("does not infer member operations from an older response", async function (assert) {
    canManage = true;
    await visit("/zlb-community/c/7/dashboard");
    await click(".w-manage-community");
    assert.dom('.w-manager__tabs [data-tab="members"]').doesNotExist();
    assert.dom('.w-manager__tabs [data-tab="emojis"]').exists();
    assert.dom("#zlb-category-name").exists();
  });

  test("renders the dashboard header with community name", async function (assert) {
    await visit("/zlb-community/c/7/dashboard");
    assert.dom("h1").hasText("Test Community");
  });

  test("renders the pinned topic", async function (assert) {
    await visit("/zlb-community/c/7/dashboard");
    assert
      .dom(".qa-dashboard-pinned-topic .topic-list-item")
      .includesText(
        "About Test Community",
        "the pinned topic is in its own card"
      );
  });

  test("links to sections without showing activity or fetching document counts", async function (assert) {
    const counts = sinon.stub().resolves({});
    sinon
      .stub(CategoryCounts.prototype, "office")
      .get(() => ({ available: true, counts }));

    await visit("/zlb-community/c/7/dashboard");
    assert
      .dom(".qa-dashboard-forum .w-community-category-button")
      .hasText("Discussion")
      .hasAttribute("href", /\/discussion\/10$/);
    const activity = ".qa-dashboard-forum .w-community-category-box__activity";
    assert.dom(activity).doesNotExist();

    this.container.lookup("service:app-events").trigger("post:created", {
      category_id: 10,
    });
    await settled();
    assert.dom(activity).doesNotExist();
    assert.true(counts.notCalled);
  });

  test("shows the heading when the selected filter has topics", async function (assert) {
    const heading = ".w-community-dashboard-topic-list__heading";
    await visit("/zlb-community/c/7/dashboard");

    assert
      .dom(`${heading} + .qa-dashboard-topic-list`)
      .exists("the heading appears just above the list");
    assert
      .dom(heading)
      .hasText("What the community says:", "the topic list has a heading");

    await click(".qa-dashboard-topic-list-filter-hot");

    assert
      .dom(heading)
      .doesNotExist("the empty list has no discussion heading");
    assert
      .dom(".qa-dashboard-topic-list-empty-heading")
      .hasText("No topics yet", "the empty list shows its own heading");

    await click(".qa-dashboard-topic-list-filter-latest");

    assert.dom(heading).exists("the heading returns with the populated list");
  });

  test("renders independent links for forum, calendar, subcategory and event", async function (assert) {
    await visit("/zlb-community/c/7/dashboard");

    assert
      .dom(".qa-dashboard-forum > .w-community-card__link")
      .hasAttribute("href", "/c/test-community/7", "the card opens the forum")
      .hasAttribute("aria-label", "Forum", "the forum link has a label");
    assert
      .dom(".qa-dashboard-forum a.w-community-category-button")
      .hasAttribute(
        "href",
        "/c/test-community/discussion/10",
        "the subcategory keeps its own link"
      );
    assert
      .dom(
        ".w-community-upcoming-events .w-community-card > .w-community-card__link"
      )
      .hasAttribute(
        "href",
        "/zlb-community/c/7/calendar",
        "the card opens the calendar"
      )
      .hasAttribute("aria-label", "Calendar", "the calendar link has a label");
    assert
      .dom(".w-community-upcoming-events-list a")
      .hasAttribute(
        "href",
        "/t/game-night/44/1",
        "the event keeps its own link"
      );
    assert
      .dom(".qa-dashboard-lobby")
      .doesNotExist("events without a lobby only have their topic link");
  });

  test("keeps each lobby next to its event even beyond the calendar limit", async function (assert) {
    eventLobbies = [
      { event_id: 124, name: "Reading" },
      { event_id: 123, name: "Tabletop" },
    ];

    await visit("/zlb-community/c/7/dashboard");

    const row = ".w-community-upcoming-events-list li";
    assert.dom(row).exists({ count: 2 }, "the listed event is not duplicated");
    assert
      .dom(row + ' a[href="/t/game-night/44/1"] + a')
      .hasText("Lobby →", "the action is a short link")
      .hasAttribute(
        "href",
        "/zlb-community/c/7/event/123/lobby",
        "the event id determines the destination"
      );
    assert
      .dom(row + ' a[href="/p/124"] + a')
      .hasAttribute(
        "href",
        "/zlb-community/c/7/event/124/lobby",
        "a lobby missing from the calendar stays reachable"
      );
  });

  test("failed event loads can be retried and an empty response is distinct", async function (assert) {
    const eventService = this.container.lookup(
      "service:discourse-post-event-service"
    );
    const fetch = sinon.stub(eventService, "fetchEvents");
    fetch.onFirstCall().rejects(new Error("Service unavailable"));
    fetch.onSecondCall().resolves([]);
    try {
      await visit("/zlb-community/c/7/dashboard");
      assert.dom(".w-community-upcoming-events [role='alert']").exists();
      assert.dom(".w-community-no-upcoming-events").doesNotExist();

      await click(".w-community-upcoming-events .retry-events");
      assert.dom(".w-community-upcoming-events [role='alert']").doesNotExist();
      assert.dom(".w-community-no-upcoming-events").exists();
      assert.strictEqual(fetch.callCount, 2);
    } finally {
      fetch.restore();
    }
  });

  test("a late failure from the previous community leaves the current events intact", async function (assert) {
    const eventService = this.container.lookup(
      "service:discourse-post-event-service"
    );
    const previous = Promise.withResolvers();
    const fetch = sinon.stub(eventService, "fetchEvents");
    fetch.onFirstCall().returns(previous.promise);
    fetch.onSecondCall().resolves([]);
    try {
      await visit("/zlb-community/c/7/dashboard");
      await visit("/zlb-community/c/8/dashboard");
      previous.reject(new Error("Previous request failed"));
      await settled();

      assert.strictEqual(fetch.callCount, 2);
      assert.dom(".w-community-upcoming-events [role='alert']").doesNotExist();
      assert.dom(".w-community-no-upcoming-events").exists();
    } finally {
      fetch.restore();
    }
  });

  test("sets search context from the route params", async function (assert) {
    await visit("/zlb-community/c/7/dashboard");

    const search = this.container.lookup("service:search");

    assert.strictEqual(search.searchContext?.id, 7);
    assert.strictEqual(search.searchContext?.category?.id, 7);
  });

  test("updates search context when transitioning to another dashboard category", async function (assert) {
    const search = this.container.lookup("service:search");

    await visit("/zlb-community/c/7/dashboard");
    await visit("/zlb-community/c/8/dashboard");

    assert.dom(".w-community-upcoming-events-list a").doesNotExist();
    assert.dom(".w-community-no-upcoming-events").exists();
    assert.strictEqual(search.searchContext?.id, 8);
    assert.strictEqual(search.searchContext?.category?.id, 8);
  });

  test("clears search context when leaving the dashboard route", async function (assert) {
    const search = this.container.lookup("service:search");

    await visit("/zlb-community/c/7/dashboard");
    await visit("/");

    assert.strictEqual(search.searchContext, null);
  });

  test("does not leak search context when the dashboard load fails", async function (assert) {
    const search = this.container.lookup("service:search");

    await visit("/zlb-community/c/9/dashboard");

    assert.strictEqual(search.searchContext, null);
  });
});
