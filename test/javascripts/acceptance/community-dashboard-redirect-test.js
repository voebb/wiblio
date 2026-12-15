import { currentURL, visit } from "@ember/test-helpers";
import { test } from "qunit";
import DiscoveryFixtures from "discourse/tests/fixtures/discovery-fixtures";
import {
  acceptance,
  updateCurrentUser,
} from "discourse/tests/helpers/qunit-helpers";

const COMMUNITY_CATEGORY_ID = 1; // "bug" in default site fixtures; `/c/bug/1/l/latest.json` is stubbed in core pretender

function minimalDashboardJson() {
  return {
    community: {
      name: "Test community",
      description: "Short description",
      category: { id: COMMUNITY_CATEGORY_ID, slug: "bug" },
    },
    subcategories: [],
    pinned_topic_list: null,
  };
}

acceptance(
  "ZLB Community | Dashboard redirect from discovery index",
  function (needs) {
    needs.settings({ zlb_community_enabled: true });
    needs.user({
      admin: false,
      moderator: false,
      default_community_category_id: COMMUNITY_CATEGORY_ID,
    });

    needs.pretender((server, helper) => {
      server.get(`/zlb-community/c/${COMMUNITY_CATEGORY_ID}/review-status.json`, () => helper.response({ review: null }));
      server.get(
        `/zlb-community/c/${COMMUNITY_CATEGORY_ID}/dashboard.json`,
        () => helper.response(minimalDashboardJson())
      );

      // zlb-community-dashboard loads hot + latest; core pretender only wires latest for bug/1
      server.get(`/c/bug/${COMMUNITY_CATEGORY_ID}/l/hot.json`, () =>
        helper.response(
          DiscoveryFixtures[`/c/bug/${COMMUNITY_CATEGORY_ID}/l/latest.json`]
        )
      );

      server.get("/hot.json", () =>
        helper.response(DiscoveryFixtures["/latest.json"])
      );
    });

    test("redirects / to the community dashboard for a non-staff user with a default community category", async function (assert) {
      await visit("/");

      assert.strictEqual(
        currentURL(),
        `/zlb-community/c/${COMMUNITY_CATEGORY_ID}/dashboard`
      );
    });

    test("does not redirect list filter routes for non-staff user with a default community category", async function (assert) {
      await visit("/latest");
      assert.strictEqual(currentURL(), "/latest");

      await visit("/hot");
      assert.strictEqual(currentURL(), "/hot");
    });

    test("does not redirect when zlb_community_enabled is false", async function (assert) {
      this.siteSettings.zlb_community_enabled = false;

      await visit("/");
      assert.strictEqual(currentURL(), "/");
    });

    test("does not redirect without default_community_category_id", async function (assert) {
      updateCurrentUser({ default_community_category_id: null });

      await visit("/");
      assert.strictEqual(currentURL(), "/");
    });

    test("does not redirect for admins", async function (assert) {
      updateCurrentUser({
        admin: true,
        moderator: false,
        default_community_category_id: COMMUNITY_CATEGORY_ID,
      });

      await visit("/");
      assert.strictEqual(currentURL(), "/");
    });

    test("does not redirect for moderators", async function (assert) {
      updateCurrentUser({
        admin: false,
        moderator: true,
        default_community_category_id: COMMUNITY_CATEGORY_ID,
      });

      await visit("/");
      assert.strictEqual(currentURL(), "/");
    });
  }
);

acceptance("ZLB Community | Dashboard redirect (anonymous)", function (needs) {
  needs.settings({ zlb_community_enabled: true });

  test("does not redirect when not logged in", async function (assert) {
    await visit("/");
    assert.strictEqual(currentURL(), "/");
  });
});
