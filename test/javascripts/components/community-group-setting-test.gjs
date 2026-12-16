import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import Form from "discourse/components/form";
import PluginOutlet from "discourse/components/plugin-outlet";
import lazyHash from "discourse/helpers/lazy-hash";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";

module("Integration | Community group setting", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    this.siteSettings.zlb_community_enabled = true;
    this.category = { custom_fields: {} };
  });

  test("uses the supplied form even when the legacy flag is off", async function (assert) {
    this.siteSettings.enable_simplified_category_creation = false;
    await render(
      <template>
        <Form @data={{this.category}} as |form|>
          <PluginOutlet
            @name="category-custom-settings"
            @outletArgs={{lazyHash category=this.category form=form}}
          />
        </Form>
      </template>
    );
    assert
      .dom('[data-testid="community-group-settings"] .group-chooser')
      .exists({ count: 1 });
    assert.dom(".community-group-setting").doesNotExist();
  });

  test("keeps the classic group field when there is no form", async function (assert) {
    this.siteSettings.enable_simplified_category_creation = false;
    await render(
      <template>
        <PluginOutlet
          @name="category-custom-settings"
          @outletArgs={{lazyHash category=this.category}}
        />
      </template>
    );
    assert.dom(".community-group-setting .group-chooser").exists({ count: 1 });
  });
});
