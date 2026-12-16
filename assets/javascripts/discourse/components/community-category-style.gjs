import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import EmojiPickerContent from "discourse/components/emoji-picker/content";
import DMenu from "discourse/float-kit/components/d-menu";
import { eq } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import DIconGridPickerContent from "discourse/ui-kit/d-icon-grid-picker/content";
import DNameStyleInput from "discourse/ui-kit/d-name-style-input" with {
  discourseImport: "optional",
};
import DTabs from "discourse/ui-kit/d-tabs";
import dEmoji from "discourse/ui-kit/helpers/d-emoji";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

class StylePanel extends Component {
  @service siteSettings;

  @tracked
  tab =
    this.args.type === "emoji" && this.siteSettings.enable_emoji
      ? "emoji"
      : "icon";

  @action
  activate(tab) {
    this.tab = tab;
  }

  @action
  pick(type, value) {
    this.args.onChange(type, value);
    this.args.close();
  }

  <template>
    <DTabs
      class="category-name-style__tabs"
      @active={{this.tab}}
      @label={{i18n "category.style"}}
      @onActivate={{this.activate}}
      as |tabs|
    >
      <tabs.Tab @key="icon" @label={{i18n "category.styles.icon"}}>
        <DIconGridPickerContent
          @onSelect={{fn this.pick "icon"}}
          @showNames={{true}}
          @value={{if (eq @type "icon") @symbol}}
        />
      </tabs.Tab>
      {{#if this.siteSettings.enable_emoji}}
        <tabs.Tab @key="emoji" @label={{i18n "category.styles.emoji"}}>
          <EmojiPickerContent
            @close={{@close}}
            @compact={{true}}
            @context="topic"
            @didSelectEmoji={{fn @onChange "emoji"}}
            @selected={{if (eq @type "emoji") @symbol}}
          />
        </tabs.Tab>
      {{/if}}
      <tabs.Tab @key="square" @label={{i18n "category.styles.square"}}>
        <DButton
          class="btn-default"
          @action={{fn this.pick "square" null}}
          @icon="square-full"
          @label="zlb_manage.use_square"
        />
      </tabs.Tab>
    </DTabs>
  </template>
}

// Core versions before 2026.12 provide the picker but not its input wrapper.
const StyleInput =
  DNameStyleInput ??
  <template>
    <div class="w-category-style-row">
      <DMenu
        @identifier={{@identifier}}
        @ariaLabel={{@styleLabel}}
        @title={{@styleLabel}}
        @triggerClass="btn-default d-name-style-input__trigger"
      >
        <:trigger>{{yield to="preview"}}</:trigger>
        <:content as |menu|>{{yield menu to="content"}}</:content>
      </DMenu>
      {{yield}}
    </div>
  </template>;

export default class CommunityCategoryStyle extends Component {
  get styleLabel() {
    const { type, symbol } = this.args;
    if (!DNameStyleInput) {
      return i18n("category.style");
    }
    if (type === "icon" && symbol) {
      return i18n("category.choose_style_with_icon", { name: symbol });
    }
    if (type === "emoji" && symbol) {
      return i18n("category.choose_style_with_emoji", { name: symbol });
    }
    return i18n("category.choose_style", {
      style: i18n("category.styles.square"),
    });
  }

  <template>
    <StyleInput
      @color={{@color}}
      @identifier="w-category-style"
      @styleLabel={{this.styleLabel}}
    >
      <:preview>
        {{#if (eq @type "emoji")}}
          {{dEmoji @symbol}}
        {{else if (eq @type "icon")}}
          {{dIcon @symbol ignoreMissing=true}}
        {{else if DNameStyleInput}}
          <span class="category-name-style__square"></span>
        {{else}}
          {{dIcon "square-full"}}
        {{/if}}
      </:preview>
      <:content as |menu|>
        <StylePanel
          @close={{menu.close}}
          @onChange={{@onChange}}
          @symbol={{@symbol}}
          @type={{@type}}
        />
      </:content>
      <:default>{{yield}}</:default>
    </StyleInput>
  </template>
}
