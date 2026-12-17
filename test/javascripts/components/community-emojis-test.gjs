import { tracked } from "@glimmer/tracking";
import { trustHTML } from "@ember/template";
import {
  click,
  fillIn,
  render,
  settled,
  triggerKeyEvent,
} from "@ember/test-helpers";
import { module, test } from "qunit";
import EmojiPicker from "discourse/components/emoji-picker";
import { withPluginApi } from "discourse/lib/plugin-api";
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
    withPluginApi((api) => {
      api.renderAfterWrapperOutlet(
        "emoji-picker-filter-container",
        CommunityEmojiPicker
      );
    });
    pretender.get("/emojis.json", () =>
      response({
        "smileys_&_emotion": [{ name: "smile" }],
        custom: [{ name: "wave" }],
      })
    );
    pretender.get("/emojis/search-aliases.json", () => response([]));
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
    await render(
      <template>
        <div id="reply-control">
          <EmojiPicker @btnClass="insert-composer-emoji" @inline={{true}} />
        </div>
      </template>
    );
    await click(".insert-composer-emoji");
    const image = ".w-emoji-picker__option img";
    const icon = ".emoji-picker__sections-nav button:last-child .d-icon-users";
    assert
      .dom(image)
      .hasAttribute(
        "src",
        "/zlb-community/c/7/emojis/27.png",
        "the first group is available"
      );
    assert.dom(icon).exists("a neutral group icon follows site groups");
    assert
      .dom(".emoji-picker__section-btn[data-section='custom']")
      .exists("site custom groups remain available");

    target.value = community(8);
    await settled();
    assert
      .dom(image)
      .hasAttribute(
        "src",
        "/zlb-community/c/8/emojis/28.png",
        "the same name resolves in the new community"
      );
    assert.dom(icon).exists("the same icon represents both groups");

    target.value = { id: 9 };
    await settled();
    assert.dom(image).doesNotExist("no group outside a community");
    assert
      .dom(".emoji-picker__section-btn[data-section='w-community']")
      .doesNotExist("no orphaned button");
    this.composer.model = { privateMessage: true, category: community(7) };
    assert.strictEqual(
      this.emojis.forComposer,
      undefined,
      "private messages have no collection"
    );
    assert.strictEqual(
      this.emojis.forChannel({ isCategoryChannel: false, chatableId: 7 }),
      undefined,
      "unresolved channels have no collection"
    );
  });

  test("isolates direct chats and distinguishes shared emojis with the same name", async function (assert) {
    const channel = { isDirectMessageChannel: true, id: 44 };
    let items = [
      { id: 22, category_id: 7, name: "eule", community_name: "Mitte" },
      { id: 32, category_id: 8, name: "eule", community_name: "West" },
    ];
    pretender.get("/zlb-community/chat/44/emojis.json", () =>
      response({ emojis: items })
    );
    const catalog = this.emojis.forChannel(channel);
    await settled();
    assert.deepEqual(
      catalog.emojis.map(({ code, url }) => [code, url]),
      [
        [":eule~22:", "/zlb-community/c/7/emojis/22.png"],
        [":eule~32:", "/zlb-community/c/8/emojis/32.png"],
      ]
    );
    items = [];
    this.emojis.forChannel(channel).recheck();
    assert.true(catalog.checking);
    await settled();
    assert.false(catalog.checking);
    assert.deepEqual(
      catalog.emojis,
      [],
      "reopening the picker checks current memberships"
    );
    assert.strictEqual(
      this.emojis.forChannel({ isDirectMessageChannel: true }),
      undefined
    );
  });

  test("finds community emoji by name without adding them to global favorites", async function (assert) {
    this.composer.model = { category: community(7) };
    const events = this.owner.lookup("service:app-events");
    const insert = (text) => assert.step(text);
    events.on("composer:insert-text", insert);
    await render(
      <template>
        <div id="reply-control">
          <EmojiPicker @btnClass="insert-composer-emoji" @inline={{true}} />
        </div>
      </template>
    );
    await click(".insert-composer-emoji");
    await fillIn(".emoji-picker__filter input", "zzzzzz");
    assert
      .dom(".w-emoji-picker")
      .doesNotExist("unrelated names are filtered out");
    await fillIn(".emoji-picker__filter input", "Eule");
    assert
      .dom(".w-emoji-picker__option")
      .exists("partial names match regardless of case");
    await triggerKeyEvent(".w-emoji-picker__option", "keydown", "Enter");
    events.off("composer:insert-text", insert);
    assert.verifySteps([":leseeule: "], "enter inserts one shortcode");
    assert.dom(".emoji-picker").doesNotExist("the popup closes");
    await click(".insert-composer-emoji");
    assert
      .dom(
        ".emoji-picker__section[data-section='favorites'] [data-emoji='leseeule']"
      )
      .doesNotExist("no community emoji in site favorites");
  });

  test("keeps other emoji pickers independent of an open composer", async function (assert) {
    this.composer.model = { category: community(7) };
    await render(
      <template>
        <EmojiPicker @btnClass="status-picker" @inline={{true}} />
      </template>
    );
    await click(".status-picker");
    assert
      .dom(".emoji-picker__sections-nav")
      .exists("the regular picker opens");
    assert
      .dom("[data-section='w-community']")
      .doesNotExist("only post and chat composers show the group");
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
