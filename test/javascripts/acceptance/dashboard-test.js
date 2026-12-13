import { click, currentURL, settled, visit } from "@ember/test-helpers";
import { test } from "qunit";
import sinon from "sinon";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

acceptance("ZLB Community | Dashboard", function (needs) {
  needs.user();
  needs.settings({
    zlb_community_enabled: true,
    discourse_events_enabled: true,
    discourse_post_event_enabled: true,
  });
  needs.site({
    nextcloud_office_origin: "https://office.example.com",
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
    server.get(
      "/nextcloud-office/categories/10/document-links.json",
      (request) => {
        const agenda = {
          reference_id: "agenda",
          link_label: "Agenda",
          post_url: "/t/agenda/50/1",
        };
        if (request.queryParams.before === "25") {
          return helper.response({
            documents: [
              agenda,
              {
                reference_id: "notes",
                topic_title: "Meeting notes",
                post_url: "/t/meeting-notes/51/2",
              },
            ],
            next_before: null,
          });
        }

        return helper.response({ documents: [agenda], next_before: 25 });
      }
    );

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

    server.get("/zlb-community/c/7/dashboard.json", () => {
      return helper.response({
        community: {
          name: "Test Community",
          category: { id: 7, slug: "test-community" },
        },
        subcategories: [{ id: 10 }],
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

  test("opens the category documents without following the category link", async function (assert) {
    this.siteSettings.nextcloud_office_enabled = true;
    await visit("/zlb-community/c/7/dashboard");

    const box = ".qa-dashboard-forum .zlb-community-category-box";
    const button = `${box} .zlb-community-category-box__documents`;
    assert
      .dom(`${box} .zlb-community-category-box__posts`)
      .hasText("Posts 4", "the box shows the category post count");
    assert
      .dom(`${box} a .zlb-community-category-box__documents`)
      .doesNotExist("the document button is outside the category link");

    await click(button);

    assert
      .dom(button)
      .hasText(
        "Documents 2",
        "the count includes unique documents across pages"
      );
    assert.strictEqual(
      currentURL(),
      "/zlb-community/c/7/dashboard",
      "opening the popup keeps the dashboard route"
    );
    const modal = ".zlb-community-category-documents";
    assert
      .dom(modal)
      .includesText("Documents in Discussion", "the title names the category");
    assert
      .dom(`${modal} li`)
      .exists({ count: 2 }, "each document appears once across pages");
    assert
      .dom(`${modal} a[href="/t/agenda/50/1"]`)
      .hasText("Agenda", "the document links to its published post");
  });

  test("shows the heading when the selected filter has topics", async function (assert) {
    const heading = ".zlb-community-dashboard-topic-list__heading";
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
      .dom(".qa-dashboard-forum > .zlb-community-card__link")
      .hasAttribute("href", "/c/test-community/7", "the card opens the forum")
      .hasAttribute("aria-label", "Forum", "the forum link has a label");
    assert
      .dom(".qa-dashboard-forum a.zlb-community-category-button")
      .hasAttribute(
        "href",
        "/c/test-community/discussion/10",
        "the subcategory keeps its own link"
      );
    assert
      .dom(
        ".zlb-community-upcoming-events .zlb-community-card > .zlb-community-card__link"
      )
      .hasAttribute(
        "href",
        "/zlb-community/c/7/calendar",
        "the card opens the calendar"
      )
      .hasAttribute("aria-label", "Calendar", "the calendar link has a label");
    assert
      .dom(".zlb-community-upcoming-events-list a")
      .hasAttribute(
        "href",
        "/t/game-night/44/1",
        "the event keeps its own link"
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
      assert.dom(".zlb-community-upcoming-events [role='alert']").exists();
      assert.dom(".zlb-community-no-upcoming-events").doesNotExist();

      await click(".zlb-community-upcoming-events .retry-events");
      assert
        .dom(".zlb-community-upcoming-events [role='alert']")
        .doesNotExist();
      assert.dom(".zlb-community-no-upcoming-events").exists();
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
      assert
        .dom(".zlb-community-upcoming-events [role='alert']")
        .doesNotExist();
      assert.dom(".zlb-community-no-upcoming-events").exists();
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

    assert.dom(".zlb-community-upcoming-events-list a").doesNotExist();
    assert.dom(".zlb-community-no-upcoming-events").exists();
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
