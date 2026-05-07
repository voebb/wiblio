import Service from "@ember/service";
import { settled, visit } from "@ember/test-helpers";
import { test } from "qunit";
import presencePretender, {
  clearState,
  joinChannel,
  leaveChannel,
} from "discourse/tests/helpers/presence-pretender";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

const CATEGORY_ID = 1;
const EVENT_ID = 1;
const CHANNEL_ID = 10;

const ALICE = { id: 1, username: "alice" };
const BOB = { id: 2, username: "bob" };

class StubChatChannelsManager extends Service {
  store(channel) {
    return channel;
  }
}

class StubChatApi extends Service {
  listChannelMemberships() {
    return {
      load: async () => {},
      items: [{ user: ALICE }, { user: BOB }],
    };
  }
}

acceptance("ZLB Community | Lobby | Participant overview", function (needs) {
  needs.user();
  needs.settings({ zlb_community_enabled: true });

  needs.pretender((server, helper) => {
    presencePretender.call(server, helper);

    server.get(`/zlb-community/c/${CATEGORY_ID}/event/${EVENT_ID}/lobby`, () =>
      helper.response({
        community: { name: "Drum Lovers", category_id: CATEGORY_ID },
        channel: {
          id: CHANNEL_ID,
          chatable_type: "Category",
          meta: { message_bus_last_ids: {} },
          current_user_membership: { following: true },
          chatable: {},
        },
        topic: { id: 1, slug: "event-topic", title: "Event Topic" },
      })
    );
  });

  needs.hooks.afterEach(() => clearState());

  test("badge shows 0 when no members are online", async function (assert) {
    this.owner.register(
      "service:chat-channels-manager",
      StubChatChannelsManager
    );
    this.owner.register("service:chat-api", StubChatApi);

    await visit(`/zlb-community/c/${CATEGORY_ID}/event/${EVENT_ID}/lobby`);

    assert.dom(".zlb-community-badge").hasText("0");
    assert
      .dom(".zlb-community-user-pill-list .zlb-community-user-pill")
      .doesNotExist();
  });

  test("badge updates when members join or leave", async function (assert) {
    this.owner.register(
      "service:chat-channels-manager",
      StubChatChannelsManager
    );
    this.owner.register("service:chat-api", StubChatApi);

    await joinChannel("/chat/online", ALICE);

    await visit(`/zlb-community/c/${CATEGORY_ID}/event/${EVENT_ID}/lobby`);

    assert.dom(".zlb-community-badge").hasText("1");
    assert
      .dom(".zlb-community-user-pill-list .zlb-community-user-pill__username")
      .exists({ count: 1 });
    assert.dom(".zlb-community-user-pill-list").includesText("alice");

    await joinChannel("/chat/online", BOB);

    assert.dom(".zlb-community-badge").hasText("2");
    assert
      .dom(".zlb-community-user-pill-list .zlb-community-user-pill__username")
      .exists({ count: 2 });
    assert.dom(".zlb-community-user-pill-list").includesText("alice");
    assert.dom(".zlb-community-user-pill-list").includesText("bob");

    await leaveChannel("/chat/online", ALICE);

    assert.dom(".zlb-community-badge").hasText("1");
    assert
      .dom(".zlb-community-user-pill-list .zlb-community-user-pill__username")
      .exists({ count: 1 });
    assert.dom(".zlb-community-user-pill-list").doesNotIncludeText("alice");
    assert.dom(".zlb-community-user-pill-list").includesText("bob");
  });

  test("refreshes the participant list when a profile is updated", async function (assert) {
    let memberData = [{ user: ALICE }];

    class DynamicChatApi extends Service {
      listChannelMemberships() {
        return { load: async () => {}, items: memberData };
      }
    }

    this.owner.register(
      "service:chat-channels-manager",
      StubChatChannelsManager
    );
    this.owner.register("service:chat-api", DynamicChatApi);

    await joinChannel("/chat/online", ALICE);

    await visit(`/zlb-community/c/${CATEGORY_ID}/event/${EVENT_ID}/lobby`);

    assert.dom(".zlb-community-user-pill-list").doesNotIncludeText("Alice");

    memberData = [{ user: { ...ALICE, name: "Alice" } }];
    this.owner
      .lookup("service:app-events")
      .trigger("zlb-community:profile-updated");
    await settled();

    assert.dom(".zlb-community-user-pill-list").includesText("Alice");
  });

  test("badge does not count online users who are not channel members", async function (assert) {
    this.owner.register(
      "service:chat-channels-manager",
      StubChatChannelsManager
    );
    this.owner.register("service:chat-api", StubChatApi);

    await joinChannel("/chat/online", ALICE);
    await joinChannel("/chat/online", { id: 99, username: "outsider" });

    await visit(`/zlb-community/c/${CATEGORY_ID}/event/${EVENT_ID}/lobby`);

    assert.dom(".zlb-community-badge").hasText("1");
    assert
      .dom(".zlb-community-user-pill-list .zlb-community-user-pill")
      .exists({ count: 1 });
    assert
      .dom(".zlb-community-user-pill-list .zlb-community-user-pill__username")
      .hasText("alice");
  });
});
