import Component from "@glimmer/component";
import { fn } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DMenu from "discourse/float-kit/components/d-menu";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";

export default class CommunityEmojiPicker extends Component {
  @service communityEmojis;

  get catalog() {
    return this.args.catalog ?? this.communityEmojis.forComposer;
  }

  @action
  pick(emoji) {
    if (!this.catalog?.emojis.includes(emoji)) {
      return;
    }
    const select = this.args.onSelect ?? this.args.data.onSelect;
    select(`${emoji.code} `);
    this.args.close();
  }

  <template>
    {{#if this.catalog.emojis.length}}
      <div class="w-emoji-picker">
        <strong>{{i18n "wiblio_emojis.title"}}</strong>
        <div class="w-emoji-picker__grid">
          {{#each this.catalog.emojis key="id" as |emoji|}}
            <DButton
              class="btn-flat w-emoji-picker__option"
              @action={{fn this.pick emoji}}
              @translatedTitle={{emoji.code}}
            >
              <img
                alt={{emoji.code}}
                height="32"
                src={{emoji.url}}
                width="32"
              />
            </DButton>
          {{/each}}
        </div>
      </div>
    {{/if}}
  </template>
}

export class ChatEmojiPicker extends Component {
  @service communityEmojis;

  get catalog() {
    return this.communityEmojis.forChannel(this.args.outletArgs.channel);
  }

  @action
  insert(code) {
    const { composer } = this.args.outletArgs;
    if (!composer.disabled) {
      composer.editor.insertTypedText(code);
      composer.composer.focus();
    }
  }

  <template>
    {{#if this.catalog.emojis.length}}
      <DMenu
        class="chat-composer-button btn-transparent w-chat-emojis"
        @disabled={{@outletArgs.composer.disabled}}
        @icon="face-grin-stars"
        @identifier="w-chat-emojis"
        @modalForMobile={{true}}
        @title={{i18n "wiblio_emojis.title"}}
        as |menu|
      >
        <CommunityEmojiPicker
          @catalog={{this.catalog}}
          @close={{menu.close}}
          @onSelect={{this.insert}}
        />
      </DMenu>
    {{/if}}
  </template>
}
