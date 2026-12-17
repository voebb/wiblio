import { tracked } from "@glimmer/tracking";
import { trustHTML } from "@ember/template";
import { click, render, settled } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import pretender, { response } from "discourse/tests/helpers/create-pretender";
import DDecoratedHtml from "discourse/ui-kit/d-decorated-html";
import CommunityEmojiPicker from "../discourse/components/community-emoji-picker";
import decorateCommunityEmojis from "../discourse/lib/community-emoji-renderer";

function community(id) {
  return { id, custom_fields: { zlb_community_community_group_id: id + 10 } };
}

module("Wiblio | Component | CommunityEmojis", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    this.siteSettings.zlb_community_enabled = true;
    this.siteSettings.enable_emoji = true;
    this.emojis = this.owner.lookup("service:community-emojis");
    this.composer = this.owner.lookup("service:composer");
    for (const id of [7, 8]) {
      pretender.get(`/zlb-community/c/${id}/emojis.json`, () =>
        response({ limit: 50, emojis: [{ id: id + 20, name: "leseeule" }] })
      );
    }
  });

  test("uses the composer target and never falls back to the default community", async function (assert) {
    this.currentUser.default_community_category_id = 7;
    const target = tracked(community(7));
    this.composer.model = {
      get category() {
        return target.value;
      },
    };
    const select = (code) => assert.step(code);
    const close = () => assert.step("close");
    await render(
      <template>
        <CommunityEmojiPicker @close={{close}} @onSelect={{select}} />
      </template>
    );
    const image = ".w-emoji-picker__option img";
    assert.dom(image).hasAttribute("src", "/zlb-community/c/7/emojis/27.png");
    await click(image);
    assert.verifySteps([":leseeule: ", "close"]);

    target.value = community(8);
    await settled();
    assert.dom(image).hasAttribute("src", "/zlb-community/c/8/emojis/28.png");

    target.value = { id: 9 };
    await settled();
    assert.dom(image).doesNotExist();
    this.composer.model = { privateMessage: true, category: community(7) };
    assert.strictEqual(this.emojis.forComposer, undefined);
    assert.strictEqual(
      this.emojis.forChannel({ isCategoryChannel: false, chatableId: 7 }),
      undefined
    );
  });

  test("leaves code, links and unknown shortcodes intact and updates a moved topic", async function (assert) {
    const target = tracked(community(7));
    const post = {
      topic: {
        get category() {
          return target.value;
        },
      },
    };
    const html = trustHTML(
      '<p>:leseeule: :unknown: <code>:leseeule:</code> <a href="/">:leseeule:</a></p>'
    );
    await render(
      <template>
        <DDecoratedHtml
          @decorate={{decorateCommunityEmojis}}
          @html={{html}}
          @model={{post}}
        />
      </template>
    );

    assert.dom(".w-community-emoji").exists({ count: 1 });
    assert.dom("p").includesText(":unknown:");
    assert.dom("code").hasText(":leseeule:");
    assert.dom("a").hasText(":leseeule:");
    target.value = null;
    await settled();
    assert.dom(".w-community-emoji").doesNotExist();
    assert.dom("p").includesText(":leseeule: :unknown:");
  });
});
