import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import Expander from "../discourse/components/expander";

module("ZLB Community | Component | expander", function (hooks) {
  setupRenderingTest(hooks);

  test("renders the title from the @title argument", async function (assert) {
    await render(<template><Expander @title="My Title" /></template>);

    assert.dom(".zlb-community-expander__title").hasText("My Title");
  });

  test("hides the title visually when @hideTitle is true", async function (assert) {
    await render(
      <template>
        <Expander @title="Hidden Title" @hideTitle={{true}} />
      </template>
    );

    assert.dom(".zlb-community-expander__title").hasText("Hidden Title");
    assert.dom(".zlb-community-expander__title").hasClass("sr-only");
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
