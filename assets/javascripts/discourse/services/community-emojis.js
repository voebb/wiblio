import { tracked } from "@glimmer/tracking";
import Service, { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import getURL from "discourse/lib/get-url";
import Category from "discourse/models/category";
import communityRequest from "../lib/community-request";

class Catalog {
  @tracked emojis = [];
  @tracked error;
  @tracked limit;

  #path;
  #request;
  #expiresAt = 0;

  constructor(rootId) {
    this.#path = `c/${rootId}/emojis`;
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
        this.emojis = emojis.map(({ id, name }) => ({
          id,
          name,
          code: `:${name}:`,
          url: getURL(`${this.url}/${id}.png`),
        }));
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
    if (channel?.isCategoryChannel) {
      return this.forCategory(Category.findById(channel.chatableId));
    }
  }

  forRoot(rootId) {
    if (
      !rootId ||
      !this.currentUser ||
      !this.siteSettings.zlb_community_enabled ||
      !this.siteSettings.enable_emoji
    ) {
      return;
    }
    if (!this.#catalogs.has(rootId)) {
      this.#catalogs.set(rootId, new Catalog(rootId));
    }
    const catalog = this.#catalogs.get(rootId);
    catalog.refresh();
    return catalog;
  }
}
