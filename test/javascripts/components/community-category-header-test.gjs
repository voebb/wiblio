import { getOwner } from "@ember/owner";
import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import PluginOutlet from "discourse/components/plugin-outlet";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";

module(
  "Integration | Component | ZLB Community | CommunityCategoryHeader",
  function (hooks) {
    setupRenderingTest(hooks, { stubRouter: true });
    hooks.beforeEach(function () {
      this.siteSettings.zlb_community_enabled = true;
    });

    test("renders nothing when category is not a community category", async function (assert) {
      const category = { id: 1, name: "General", custom_fields: {} };
      const router = getOwner(this).lookup("service:router");
      router.currentRouteName = "discovery.category";
      router.currentRoute = {
        attributes: { category },
      };

      await render(
        <template><PluginOutlet @name="above-main-container" /></template>
      );

      assert.dom(".zlb-community-category-header").doesNotExist();
    });

    test("renders subcategory buttons and forum title when category is a community category", async function (assert) {
      const site = getOwner(this).lookup("service:site");
      const router = getOwner(this).lookup("service:router");

      const subcategories = [
        {
          id: 10,
          name: "Events",
          url: "/c/events/10",
          description_text: "Community events",
          parent_category_id: 555,
        },
        {
          id: 11,
          name: "Announcements",
          url: "/c/announcements/11",
          description_text: "News and updates",
          parent_category_id: 555,
        },
      ];

      const category = {
        id: 555,
        name: "My Community",
        custom_fields: { zlb_community_community_group_id: "42" },
      };

      router.currentRouteName = "discovery.category";
      router.currentRoute = {
        attributes: { category },
      };

      site.categories.push(...subcategories);

      await render(
        <template><PluginOutlet @name="above-main-container" /></template>
      );

      assert.dom(".zlb-community-category-header").exists();
      assert.dom(".zlb-community-category-button").exists({ count: 2 });
      assert
        .dom(
          ".zlb-community-category-box:first-child .zlb-community-category-button"
        )
        .hasText(/Events/);
      assert
        .dom(
          ".zlb-community-category-box:nth-child(2) .zlb-community-category-button"
        )
        .hasText(/Announcements/);
      assert.dom(".qa-header-title").hasText(/Forum/);
    });

    test("renders subcategory buttons and subcategory title when category is a subcategory of a community category", async function (assert) {
      const site = getOwner(this).lookup("service:site");
      const router = getOwner(this).lookup("service:router");

      const parentCategory = {
        id: 555,
        name: "My Community",
        custom_fields: { zlb_community_community_group_id: "42" },
      };

      const childCategory = {
        id: 666,
        name: "Discussions",
        parent_category_id: 555,
        custom_fields: {},
      };

      const subcategories = [
        {
          id: 10,
          name: "Events",
          url: "/c/events/10",
          description_text: "Community events",
          parent_category_id: 555,
        },
        childCategory,
      ];

      router.currentRouteName = "discovery.category";
      router.currentRoute = {
        attributes: { category: childCategory },
      };

      site.categories.push(parentCategory, ...subcategories);

      await render(
        <template><PluginOutlet @name="above-main-container" /></template>
      );

      assert.dom(".zlb-community-category-header").exists();
      assert.dom(".zlb-community-category-button").exists({ count: 2 });
      assert
        .dom(
          ".zlb-community-category-box:first-child .zlb-community-category-button"
        )
        .hasText(/Events/);
      assert
        .dom(
          ".zlb-community-category-box:nth-child(2) .zlb-community-category-button"
        )
        .hasText(/Discussions/);
      assert.dom(".qa-header-title").hasText(/Discussions/);
    });

    test("renders only the title when category has no subcategories", async function (assert) {
      const router = getOwner(this).lookup("service:router");

      const category = {
        id: 555,
        name: "My Community",
        custom_fields: { zlb_community_community_group_id: "42" },
      };

      router.currentRouteName = "discovery.category";
      router.currentRoute = {
        attributes: { category },
      };

      await render(
        <template><PluginOutlet @name="above-main-container" /></template>
      );

      assert.dom(".zlb-community-category-header").exists();
      assert.dom(".zlb-community-category-button").doesNotExist();
      assert.dom(".qa-header-title").hasText(/Forum/);
    });

    test("does not render when on community dashboard", async function (assert) {
      const router = getOwner(this).lookup("service:router");

      const category = {
        id: 555,
        name: "My Community",
        custom_fields: { zlb_community_community_group_id: "42" },
      };

      router.currentRouteName = "zlbCommunityDashboard";
      router.currentRoute = {
        attributes: { category },
      };

      await render(
        <template><PluginOutlet @name="above-main-container" /></template>
      );

      assert.dom(".zlb-community-category-header").doesNotExist();
    });

    test("renders nothing when zlb_community_enabled is false", async function (assert) {
      const site = getOwner(this).lookup("service:site");
      const router = getOwner(this).lookup("service:router");

      this.siteSettings.zlb_community_enabled = false;

      const category = {
        id: 555,
        name: "My Community",
        custom_fields: { zlb_community_community_group_id: "42" },
      };

      const subcategories = [
        {
          id: 10,
          name: "Events",
          url: "/c/events/10",
          description_text: "Community events",
          parent_category_id: 555,
        },
        {
          id: 11,
          name: "Announcements",
          url: "/c/announcements/11",
          description_text: "News and updates",
          parent_category_id: 555,
        },
      ];

      router.currentRouteName = "discovery.category";
      router.currentRoute = {
        attributes: { category },
      };

      site.categories.push(...subcategories);

      await render(
        <template><PluginOutlet @name="above-main-container" /></template>
      );

      assert.dom(".zlb-community-category-header").doesNotExist();
    });
  }
);
