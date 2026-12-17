import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import EmojiPicker from "discourse/components/emoji-picker";
import DButton from "discourse/ui-kit/d-button";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import dObserveIntersection from "discourse/ui-kit/modifiers/d-observe-intersection";
import { i18n } from "discourse-i18n";
import { messageForTrigger } from "./community-chat-reactions.gjs";

// Channel and thread editors can coexist. Only the composer containing the
// trigger owns this picker, even when a different channel is being viewed.
const chatEditors = new WeakMap();
const registerChat = modifier((element, [args]) => {
  const editor = element.closest(".chat-composer");
  if (editor) {
    chatEditors.set(editor, args);
    return () => chatEditors.delete(editor);
  }
});

export class ChatEmojiContext extends Component {
  @service communityEmojis;
  @service site;
  @service siteSettings;

  get needsPicker() {
    // Classic chat only provides a picker button on desktop.
    return (
      !this.siteSettings.enable_composer_picker_and_rich_chat &&
      !this.site.desktopView &&
      this.communityEmojis.forChannel(this.args.outletArgs.channel)?.emojis
        .length
    );
  }

  <template>
    <span hidden {{registerChat @outletArgs}}></span>
    {{#if this.needsPicker}}
      <EmojiPicker
        @btnClass="chat-composer-button btn-transparent --emoji"
        @context="chat"
        @didSelectEmoji={{@outletArgs.composer.onSelectEmoji}}
        @disabled={{@outletArgs.composer.disabled}}
      />
    {{/if}}
  </template>
}

// Scrolling reveals unrendered groups above the target. Re-align after
// each layout change until the picker has finished expanding those groups.
function revealSection(sections, previousHeight = 0) {
  const section = sections.querySelector(".w-emoji-picker");
  const height = sections.offsetHeight;
  if (!section || height === previousHeight) {
    return;
  }
  const scroller = sections.parentElement;
  scroller.scrollTop +=
    section.getBoundingClientRect().top - scroller.getBoundingClientRect().top;
  requestAnimationFrame(() => revealSection(sections, height));
}

export default class CommunityEmojiPicker extends Component {
  @service appEvents;
  @service communityEmojis;
  @service emojiStore;
  @service menu;

  @tracked targets;
  @tracked active = false;

  get catalog() {
    const channel = this.targets?.chat?.channel ?? this.targets?.channel;
    if (channel) {
      const catalog = this.communityEmojis.forChannel(channel);
      return catalog?.checking ? undefined : catalog;
    }
    if (this.targets) {
      return this.communityEmojis.forComposer;
    }
  }

  get matches() {
    const term = this.args.outletArgs.term
      ?.trim()
      .toLowerCase()
      .replace(/^:|:$/g, "");
    const emojis = this.catalog.emojis;
    return term ? emojis.filter((emoji) => emoji.name.includes(term)) : emojis;
  }

  get groups() {
    const groups = new Map();
    for (const emoji of this.matches) {
      const title = emoji.community ?? i18n("wiblio_emojis.title");
      if (!groups.has(title)) {
        groups.set(title, { title, emojis: [] });
      }
      groups.get(title).emojis.push(emoji);
    }
    return [...groups.values()];
  }

  @action
  attach(element) {
    const picker = element.closest(".emoji-picker");
    const identifier = picker.closest(".composer-picker")
      ? "composer-picker"
      : "emoji-picker";
    const menu = this.menu.getByIdentifier(identifier);
    const trigger = menu?.trigger;
    const select = menu?.options.data?.didSelectEmoji;
    const nav = picker.querySelector(".emoji-picker__sections-nav");
    const sections = picker.querySelector(".emoji-picker__sections");
    if (!menu || !nav || !sections) {
      return;
    }

    if (trigger?.matches?.("#reply-control .insert-composer-emoji")) {
      this.targets = { nav, sections };
    } else if (trigger?.matches?.(".chat-composer-button.--emoji")) {
      const chat = chatEditors.get(trigger.closest(".chat-composer"));
      if (chat) {
        this.targets = { nav, sections, chat };
      }
    } else if (this.args.outletArgs.context === "chat") {
      const chat = getOwner(this).lookup("service:chat");
      if (trigger?.closest?.(".react-btn")) {
        const message =
          messageForTrigger(trigger) ?? chat?.activeMessage?.model;
        if (message) {
          this.targets = { nav, sections, message, channel: message.channel };
        }
      } else if (
        select &&
        chat?.activeChannel &&
        (trigger === document.body || !trigger?.nodeType)
      ) {
        // Mobile's plus menu targets the body. The autocomplete menu uses a caret.
        this.targets = { nav, sections, channel: chat.activeChannel, select };
      }
    } else if (
      select &&
      !trigger?.nodeType &&
      this.communityEmojis.forComposer
    ) {
      this.targets = { nav, sections, select };
    }
    const channel = this.targets?.chat?.channel ?? this.targets?.channel;
    if (channel?.isDirectMessageChannel) {
      this.communityEmojis.forChannel(channel)?.recheck();
    }
  }

  @action
  showSection() {
    if (this.args.outletArgs.term) {
      this.args.outletArgs.didInputFilter("");
    }
    const { sections } = this.targets;
    requestAnimationFrame(() => revealSection(sections));
  }

  @action
  updateActive(entry) {
    this.active = entry.isIntersecting;
  }

  @action
  pick(emoji) {
    if (!this.catalog?.emojis.includes(emoji)) {
      return;
    }
    // A native selection would add this name to site-wide favorites and
    // create a rich-editor emoji node backed by the global image registry.
    const text = `${emoji.code} `;
    const { chat, message, select } = this.targets;
    if (message) {
      this.communityEmojis.react(message, emoji);
    } else if (select) {
      select(emoji.code.slice(1, -1));
    } else if (chat) {
      if (chat.composer.disabled) {
        return;
      }
      const { editor, composer } = chat.composer;
      if (editor?.insertTypedText) {
        editor.insertTypedText(text);
      } else {
        const { textarea } = composer;
        textarea.addText(textarea.getSelected(), text);
      }
      composer.focus();
    } else {
      this.appEvents.trigger("composer:insert-text", text);
    }
    this.args.outletArgs.close();
  }

  <template>
    {{#if this.emojiStore.list}}
      <span hidden {{didInsert this.attach}}></span>
    {{/if}}
    {{#if this.catalog.emojis.length}}
      {{#in-element this.targets.nav insertBefore=null}}
        <DButton
          class={{dConcatClass
            "btn-flat emoji-picker__section-btn w-emoji-picker__trigger"
            (if this.active "active")
          }}
          data-section="w-community"
          tabindex="-1"
          @action={{this.showSection}}
          @ariaLabel="wiblio_emojis.title"
          @icon="users"
          @title="wiblio_emojis.title"
        />
      {{/in-element}}
      {{#if this.matches.length}}
        {{#in-element this.targets.sections insertBefore=null}}
          <div
            aria-label={{i18n "wiblio_emojis.title"}}
            class="emoji-picker__section w-emoji-picker"
            data-section="w-community"
            role="region"
            {{dObserveIntersection
              this.updateActive
              root=this.targets.sections.parentElement
              threshold=0
            }}
          >
            {{#each this.groups as |group|}}
              <div class="emoji-picker__section-title-container">
                <h2 class="emoji-picker__section-title">{{group.title}}</h2>
              </div>
              <div class="emoji-picker__section-emojis">
                {{#each group.emojis key="id" as |emoji index|}}
                  <DButton
                    class="btn-flat emoji w-emoji-picker__option"
                    data-emoji={{emoji.name}}
                    tabindex={{if index "-1" "0"}}
                    @action={{this.pick}}
                    @actionParam={{emoji}}
                    @translatedTitle={{emoji.code}}
                  >
                    <img
                      alt={{emoji.code}}
                      height="24"
                      src={{emoji.url}}
                      width="24"
                    />
                  </DButton>
                {{/each}}
              </div>
            {{/each}}
          </div>
        {{/in-element}}
      {{/if}}
    {{/if}}
  </template>
}
