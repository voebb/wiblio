import { click, find, render, settled, waitUntil } from "@ember/test-helpers";
import { module, test } from "qunit";
import sinon from "sinon";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import pretender, { response } from "discourse/tests/helpers/create-pretender";
import CategoryCounts from "../discourse/components/category-counts";
import CategoryExpander from "../discourse/components/category-expander";

async function renderCategories() {
  const subcategories = [
    { id: 10, name: "Discussion", url: "/c/discussion/10" },
  ];
  await render(
    <template>
      <CategoryExpander
        @communityCategoryId={{7}}
        @currentCategoryId={{7}}
        @subcategories={{subcategories}}
      />
    </template>
  );
}

module("Wiblio Community | Component | CategoryExpander", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    let postCount = 5;
    pretender.get("/zlb-community/c/7/post-counts.json", () =>
      response({ counts: { 10: postCount++ } })
    );
  });

  test("refreshes post counts without Office while expanded", async function (assert) {
    sinon.stub(CategoryCounts.prototype, "office").get(() => undefined);
    await renderCategories();
    await click(".w-community-expander__summary");
    const posts = ".w-community-category-box__posts";
    await waitUntil(() => find(posts)?.textContent.includes("Posts 5"));
    assert.dom(".w-community-category-box__documents").doesNotExist();
    const appEvents = this.owner.lookup("service:app-events");
    appEvents.trigger("topic:created", { category_id: 10 });
    await settled();
    assert.dom(posts).hasText("Posts 6");
    appEvents.trigger("post:created", { category_id: 10 });
    await settled();
    assert.dom(posts).hasText("Posts 7");
  });

  test("refreshes Office counts and opens the same category in Office", async function (assert) {
    const counts = sinon.stub();
    counts.onFirstCall().resolves({ 10: 2 });
    counts.onSecondCall().resolves({ 10: 3 });
    counts.onThirdCall().rejects(new Error("Office unavailable"));
    counts.onCall(3).resolves({});
    counts.onCall(4).resolves({ 10: 0 });
    counts.onCall(5).resolves({ 10: 1 });
    const open = sinon.spy();
    sinon
      .stub(CategoryCounts.prototype, "office")
      .get(() => ({ available: true, counts, open }));
    await renderCategories();
    assert.true(counts.notCalled);
    await click(".w-community-expander__summary");
    await waitUntil(() => counts.calledOnce);
    await settled();

    const box = ".w-community-category-box";
    const button = `${box} button.w-community-category-box__documents`;
    assert.dom(`${box} a .w-community-category-box__documents`).doesNotExist();
    assert.dom(button).hasText("Documents 2");
    assert.true(counts.calledOnceWithExactly(7));
    const appEvents = this.owner.lookup("service:app-events");
    appEvents.trigger("post:created", { category_id: 10 });
    await settled();
    assert.dom(button).hasText("Documents 3");
    appEvents.trigger("topic:created", { category_id: 10 });
    await settled();
    assert
      .dom(button)
      .hasText("Documents –", "unavailable counts are not zero");
    assert.dom(`${box} .w-community-category-box__posts`).hasText("Posts 7");
    await click(button);
    assert.true(open.calledOnceWithExactly(10, { categoryName: "Discussion" }));
    appEvents.trigger("post:created", { category_id: 10 });
    await settled();
    const empty = `${box} span.w-community-category-box__documents`;
    assert.dom(empty).hasText("Documents 0");
    assert.dom(button).doesNotExist();
    appEvents.trigger("post:created", { category_id: 10 });
    await settled();
    assert.dom(empty).hasText("Documents 0");
    assert.dom(button).doesNotExist();
    appEvents.trigger("post:created", { category_id: 10 });
    await settled();
    assert.dom(empty).doesNotExist();
    assert.dom(button).hasText("Documents 1");
    await click(button);
    assert.true(open.calledTwice);
  });
});
