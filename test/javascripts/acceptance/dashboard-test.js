import { visit } from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

acceptance("ZLB Community | Dashboard", function (needs) {
  needs.user();
  needs.settings({ zlb_community_enabled: true });
  needs.site({
    categories: [
      { id: 7, name: "Test Community", slug: "test-community" },
      { id: 8, name: "Second Community", slug: "second-community" },
    ],
  });
  needs.pretender((server, helper) => {
    const emptyTopicListResponse = {
      users: [],
      primary_groups: [],
      topic_list: { topics: [] },
    };

    server.get(`/c/test-community/7/l/latest.json`, () => {
      return helper.response(emptyTopicListResponse);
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
  });

  test("renders the dashboard header with community name", async function (assert) {
    await visit("/zlb-community/c/7/dashboard");
    assert.dom("h1").hasText("Test Community");
  });

  test("renders the pinned topic", async function (assert) {
    await visit("/zlb-community/c/7/dashboard");
    assert.dom(".topic-list-item").includesText("About Test Community");
    assert
      .dom(".qa-dashboard-pinned-topic .topic-list-item")
      .exists({ count: 1 });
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
