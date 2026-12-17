import Component from "@glimmer/component";
import { cached, tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";

const SHORTCODE = /:([a-z0-9][a-z0-9_-]{0,31})(?:~([1-9]\d{0,18}))?:/g;

class InlineEmoji extends Component {
  @service communityEmojis;

  @tracked failedUrl;

  @cached
  get emoji() {
    const { channel, preview, topic, name, id } = this.args.data;
    let catalog;
    if (preview) {
      catalog = this.communityEmojis.forComposer;
    } else if (channel) {
      catalog = this.communityEmojis.forChannel(channel);
    } else if (topic && !topic.isPrivateMessage) {
      catalog = this.communityEmojis.forCategory(topic.category);
    }
    const emoji = catalog?.emojis.find((item) =>
      id
        ? item.id === id && item.name === name
        : item.code === this.args.data.code
    );
    return emoji?.url !== this.failedUrl ? emoji : null;
  }

  @action
  fallback(event) {
    this.failedUrl = event.target.getAttribute("src");
  }

  <template>
    {{~#if this.emoji~}}
      <img
        alt={{this.emoji.code}}
        class="emoji emoji-custom w-community-emoji"
        src={{this.emoji.url}}
        title={{this.emoji.code}}
        {{on "error" this.fallback}}
      />
    {{~else~}}
      {{@data.code}}
    {{~/if~}}
  </template>
}

// Keep shortcodes in the stored text. The current category determines the
// collection even after a topic move or a change of category in the composer.
export default function decorateCommunityEmojis(element, helper, channel) {
  const preview = element.classList.contains("d-editor-preview");
  const topic = helper?.model?.topic;
  if (
    !helper?.renderGlimmer ||
    (!channel && !preview && !topic) ||
    !element.textContent.includes(":")
  ) {
    return;
  }
  const doc = element.ownerDocument;
  const walker = doc.createTreeWalker(element, NodeFilter.SHOW_TEXT);
  const nodes = [];
  while (walker.nextNode()) {
    const node = walker.currentNode;
    if (
      node.data.includes(":") &&
      !node.parentElement.closest(
        "a, code, pre, kbd, script, style, textarea, .onebox"
      )
    ) {
      nodes.push(node);
    }
  }
  for (const node of nodes) {
    let start = 0;
    for (const match of node.data.matchAll(SHORTCODE)) {
      const span = doc.createElement("span");
      node.before(node.data.slice(start, match.index), span);
      helper.renderGlimmer(span, InlineEmoji, {
        name: match[1],
        id: Number(match[2]),
        code: match[0],
        channel,
        preview,
        topic,
      });
      start = match.index + match[0].length;
    }
    if (start) {
      node.data = node.data.slice(start);
    }
  }
}
