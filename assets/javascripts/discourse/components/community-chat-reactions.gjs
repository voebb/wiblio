import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import DButton from "discourse/ui-kit/d-button";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";

const messages = new WeakMap();

const registerMessage = modifier((element, [message]) => {
  const container = element.closest(".chat-message-container");
  if (container) {
    messages.set(container, message);
    return () => messages.delete(container);
  }
});

export function messageForTrigger(trigger) {
  return messages.get(trigger.closest(".chat-message-container"));
}

export default class CommunityChatReactions extends Component {
  @service communityEmojis;
  @service currentUser;

  get reactions() {
    const message = this.args.outletArgs.message;
    const items = message.reactions.filter((item) =>
      item.emoji.startsWith("wce~")
    );
    if (!items.length) {
      return;
    }
    const emojis = this.communityEmojis.forChannel(message.channel)?.emojis;
    return items.flatMap((reaction) => {
      const emoji = emojis?.find((item) => item.reaction === reaction.emoji);
      return emoji ? [{ emoji, reaction }] : [];
    });
  }

  get disabled() {
    const message = this.args.outletArgs.message;
    return (
      message.deletedAt ||
      !message.channel.canModifyMessages(this.currentUser) ||
      !message.channel.isFollowing
    );
  }

  @action
  toggle(emoji) {
    return this.communityEmojis.react(this.args.outletArgs.message, emoji);
  }

  <template>
    <span hidden {{registerMessage @outletArgs.message}}></span>
    {{#if this.reactions.length}}
      <div class="chat-message-reaction-list w-emoji-reactions">
        {{#each this.reactions as |item|}}
          <DButton
            aria-pressed={{if item.reaction.reacted "true" "false"}}
            class={{dConcatClass
              "btn-flat chat-message-reaction"
              (if item.reaction.reacted "reacted")
            }}
            @action={{this.toggle}}
            @actionParam={{item.emoji}}
            @disabled={{this.disabled}}
            @translatedTitle={{item.emoji.code}}
          >
            <img
              alt={{item.emoji.code}}
              class="emoji"
              height="20"
              src={{item.emoji.url}}
              width="20"
            />
            <span class="count">{{item.reaction.count}}</span>
          </DButton>
        {{/each}}
      </div>
    {{/if}}
  </template>
}
