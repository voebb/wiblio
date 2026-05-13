import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import Expander from "../discourse/components/expander";

module("ZLB Community | Component | expander", function (hooks) {
  setupRenderingTest(hooks);

  test("renders the title from the title slot", async function (assert) {
    await render(
      <template>
        <Expander><:title>My Title</:title></Expander>
      </template>
    );

    assert.dom(".zlb-community-expander__title").hasText("My Title");
  });

  test("renders an accessible title from the @accessibleTitle attribute", async function (assert) {
    await render(
      <template>
        <Expander @accessibleTitle="Accessible title text"><:title>My Title</:title></Expander>
      </template>
    );

    assert
      .dom(".qa-expander-accessible-title")
      .hasText("Accessible title text")
      .hasClass("sr-only");
    assert.dom(".zlb-community-expander__title").hasText("My Title");
  });

  test("renders content in the content block", async function (assert) {
    await render(
      <template>
        <Expander>
          <:content><p class="test-content">Hello</p></:content>
        </Expander>
      </template>
    );

    assert
      .dom(".zlb-community-expander__content .test-content")
      .hasText("Hello");
  });
});
