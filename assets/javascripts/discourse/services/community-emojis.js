import { tracked } from "@glimmer/tracking";
import { getOwner } from "@ember/owner";
import Service, { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import getURL from "discourse/lib/get-url";
import Category from "discourse/models/category";
import communityRequest from "../lib/community-request";

class Catalog {
  @tracked checking = false;
  @tracked emojis = [];
  @tracked error;
  @tracked limit;

  #path;
  #request;
  #expiresAt = 0;

  constructor(path) {
    this.#path = path;
  }

  get full() {
    return this.emojis.length >= this.limit;
  }

  get url() {
    return `/zlb-community/${this.#path}`;
  }

  async add(name, image) {
    await communityRequest(this.#path, { name, image_secret: image });
    await this.refresh(true);
  }

  async remove(id) {
    await ajax(`${this.url}/${id}.json`, { type: "DELETE" });
    await this.refresh(true);
  }

  recheck() {
    this.checking = true;
    if (!this.#request) {
      this.refresh(true);
    }
  }

  async refresh(force = false) {
    if (!force && (this.#request || Date.now() < this.#expiresAt)) {
      return;
    }
    const request = ajax(`${this.url}.json`);
    this.#request = request;
    try {
      const { emojis, limit } = await request;
      if (request === this.#request) {
        this.error = null;
        this.limit = limit;
        const names = new Set();
        const duplicates = new Set();
        for (const { name } of emojis) {
          if (names.has(name)) {
            duplicates.add(name);
          }
          names.add(name);
        }
        this.emojis = emojis.map(
          ({ id, name, category_id, community_name }) => ({
            id,
            name,
            community: community_name,
            code: duplicates.has(name) ? `:${name}~${id}:` : `:${name}:`,
            reaction: `wce~${id}`,
            url: getURL(
              category_id
                ? `/zlb-community/c/${category_id}/emojis/${id}.png`
                : `${this.url}/${id}.png`
            ),
          })
        );
      }
    } catch (error) {
      if (request === this.#request) {
        this.error = error;
        this.emojis = [];
      }
    } finally {
      if (request === this.#request) {
        this.#expiresAt = Date.now() + 30_000;
        this.#request = null;
        this.checking = false;
      }
    }
  }
}

export default class CommunityEmojis extends Service {
  @service communityCategoryService;
  @service composer;
  @service currentUser;
  @service siteSettings;

  #catalogs = new Map();
  #reacting = new WeakSet();

  get forComposer() {
    const model = this.composer.model;
    if (model && !model.privateMessage) {
      return this.forCategory(model.category);
    }
  }

  forCategory(category) {
    // The navigation service also has a default community outside a community.
    if (category) {
      return this.forRoot(
        this.communityCategoryService.communityCategoryIdForCategory(category)
      );
    }
  }

  forChannel(channel) {
    if (channel?.isDirectMessageChannel && channel.id > 0) {
      return this.#catalog(`chat/${channel.id}/emojis`);
    }
    if (channel?.isCategoryChannel) {
      return this.forCategory(Category.findById(channel.chatableId));
    }
  }

  forRoot(rootId) {
    if (rootId) {
      return this.#catalog(`c/${rootId}/emojis`);
    }
  }

  async react(message, emoji) {
    if (this.#reacting.has(message)) {
      return;
    }
    this.#reacting.add(message);
    const current = message.reactions.find(
      (item) => item.emoji === emoji.reaction
    );
    const action = current?.reacted ? "remove" : "add";
    try {
      await getOwner(this)
        .lookup("service:chat-api")
        .publishReaction(
          message.channel.id,
          message.id,
          emoji.reaction,
          action
        );
      message.react(
        emoji.reaction,
        action,
        this.currentUser,
        this.currentUser.id
      );
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.#reacting.delete(message);
    }
  }

  #catalog(path) {
    if (
      !this.currentUser ||
      !this.siteSettings.zlb_community_enabled ||
      !this.siteSettings.enable_emoji
    ) {
      return;
    }
    if (!this.#catalogs.has(path)) {
      this.#catalogs.set(path, new Catalog(path));
    }
    const catalog = this.#catalogs.get(path);
    catalog.refresh();
    return catalog;
  }
}
