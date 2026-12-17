import Component from "@glimmer/component";
import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import sinon from "sinon";
import Category from "discourse/models/category";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import CommunityCalendar from "../discourse/components/community-calendar";

let capturedArgs;

function stubFullCalendar(hooks) {
  hooks.beforeEach(function () {
    class FakeFullCalendar extends Component {
      constructor(owner, args) {
        super(owner, args);
        capturedArgs = args;
      }

      <template></template>
    }

    sinon
      .stub(CommunityCalendar.prototype, "FullCalendar")
      .get(() => FakeFullCalendar);
  });

  hooks.afterEach(function () {
    sinon.restore();
  });
}

module("Wiblio Community | Component | community-calendar", function (hooks) {
  setupRenderingTest(hooks);
  stubFullCalendar(hooks);

  test("passes an onDateClick handler when the user can create events", async function (assert) {
    this.currentUser.can_create_discourse_post_event = true;
    this.currentUser.can_create_topic = true;

    await render(<template><CommunityCalendar @categoryId={{7}} /></template>);

    assert.strictEqual(
      typeof capturedArgs.onDateClick,
      "function",
      "passes an onDateClick handler"
    );
  });

  test("does not pass an onDateClick handler when the user cannot create events", async function (assert) {
    this.currentUser.can_create_discourse_post_event = false;
    this.currentUser.can_create_topic = true;

    await render(<template><CommunityCalendar @categoryId={{7}} /></template>);

    assert.strictEqual(
      capturedArgs.onDateClick,
      undefined,
      "does not pass an onDateClick handler"
    );
  });

  test("does not pass an onDateClick handler when the user cannot create topics", async function (assert) {
    this.currentUser.can_create_discourse_post_event = true;
    this.currentUser.can_create_topic = false;

    await render(<template><CommunityCalendar @categoryId={{7}} /></template>);

    assert.strictEqual(
      capturedArgs.onDateClick,
      undefined,
      "does not pass an onDateClick handler"
    );
  });

  test("onDateClick opens the event composer with the resolved category", async function (assert) {
    const fakeCategory = { id: 7, name: "Test Community" };
    sinon.stub(Category, "findById").withArgs(7).returns(fakeCategory);

    this.currentUser.can_create_discourse_post_event = true;
    this.currentUser.can_create_topic = true;

    const openEventComposer = sinon.stub().resolves();
    sinon
      .stub(CommunityCalendar.prototype, "openEventComposer")
      .get(() => openEventComposer);

    await render(<template><CommunityCalendar @categoryId={{7}} /></template>);

    const info = { startStr: "2026-08-11T10:00:00", allDay: false };
    await capturedArgs.onDateClick(info);

    assert.strictEqual(
      openEventComposer.callCount,
      1,
      "calls openEventComposer"
    );

    const [args] = openEventComposer.firstCall.args;
    assert.strictEqual(
      args.category,
      fakeCategory,
      "passes the resolved category"
    );
    assert.strictEqual(args.info, info, "passes the date-click info");
    assert.strictEqual(
      args.composer,
      this.owner.lookup("service:composer"),
      "passes the composer service"
    );
    assert.strictEqual(
      args.currentUser,
      this.currentUser,
      "passes the current user"
    );
  });

  test("passes a custom button to createEvents when the user can create events", async function (assert) {
    this.currentUser.can_create_discourse_post_event = true;
    this.currentUser.can_create_topic = true;

    await render(<template><CommunityCalendar @categoryId={{7}} /></template>);

    assert.strictEqual(
      typeof capturedArgs.customButtons?.createEvent?.click,
      "function",
      "passes a createEvent custom button"
    );
  });

  test("does not pass custom buttons when the user cannot create events", async function (assert) {
    this.currentUser.can_create_discourse_post_event = false;
    this.currentUser.can_create_topic = true;

    await render(<template><CommunityCalendar @categoryId={{7}} /></template>);

    assert.strictEqual(
      capturedArgs.customButtons,
      undefined,
      "does not pass custom buttons"
    );
  });

  test("does not pass custom buttons when the user cannot create topics", async function (assert) {
    this.currentUser.can_create_discourse_post_event = true;
    this.currentUser.can_create_topic = false;

    await render(<template><CommunityCalendar @categoryId={{7}} /></template>);

    assert.strictEqual(
      capturedArgs.customButtons,
      undefined,
      "does not pass custom buttons"
    );
  });

  test("clicking the create event button opens the event composer with an all-day event", async function (assert) {
    const fakeCategory = { id: 7, name: "Test Community" };
    sinon.stub(Category, "findById").withArgs(7).returns(fakeCategory);

    this.currentUser.can_create_discourse_post_event = true;
    this.currentUser.can_create_topic = true;

    const openEventComposer = sinon.stub().resolves();
    sinon
      .stub(CommunityCalendar.prototype, "openEventComposer")
      .get(() => openEventComposer);

    await render(<template><CommunityCalendar @categoryId={{7}} /></template>);

    capturedArgs.customButtons.createEvent.click();

    assert.strictEqual(
      openEventComposer.callCount,
      1,
      "calls openEventComposer"
    );

    const [args] = openEventComposer.firstCall.args;
    assert.true(args.info.allDay, "creates an all-day event");
    assert.strictEqual(
      typeof args.info.startStr,
      "string",
      "passes a start date"
    );
    assert.strictEqual(
      args.category,
      fakeCategory,
      "passes the resolved category"
    );
  });
});

module(
  "Wiblio Community | Component | community-calendar | Anonymous user",
  function (hooks) {
    setupRenderingTest(hooks, { anonymous: true });
    stubFullCalendar(hooks);

    test("does not give options for creating events when there is no current user", async function (assert) {
      await render(
        <template><CommunityCalendar @categoryId={{7}} /></template>
      );

      assert.strictEqual(
        capturedArgs.onDateClick,
        undefined,
        "does not pass an onDateClick handler"
      );
      assert.strictEqual(
        capturedArgs.customButtons,
        undefined,
        "does not pass custom buttons"
      );
      assert.strictEqual(
        capturedArgs.rightHeaderToolbar,
        "timeGridDay,timeGridWeek,dayGridMonth,listYear",
        "does not include the create-event toolbar option"
      );
    });
  }
);
