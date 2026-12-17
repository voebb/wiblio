import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import CommunityCategoryStyle from "../discourse/components/community-category-style";

module(
  "Wiblio Community | Component | CommunityCategoryStyle",
  function (hooks) {
    setupRenderingTest(hooks);

    test("uses the Wiblio prefix for the generated style picker trigger", async function (assert) {
      await render(
        <template>
          <CommunityCategoryStyle @color="0088cc" @type="square">
            <input value="Workshop" />
          </CommunityCategoryStyle>
        </template>
      );

      assert
        .dom(".d-name-style-input__trigger")
        .hasClass("w-category-style-trigger")
        .hasAttribute("aria-label", /style/i);
      assert.dom("input").hasValue("Workshop");
    });
  }
);
