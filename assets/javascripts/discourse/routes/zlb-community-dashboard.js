import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import PreloadStore from "discourse/lib/preload-store";
import Category from "discourse/models/category";
import Topic from "discourse/models/topic";
import TopicListModel from "discourse/models/topic-list";
import { findTopicList } from "discourse/routes/build-topic-route";
import DiscourseRoute from "discourse/routes/discourse";

export default class ZlbCommunityDashboardRoute extends DiscourseRoute {
  @service router;
  @service search;
  @service store;

  async model(params) {
    const preloaded = await PreloadStore.getAndRemove(
      "zlb-community-dashboard"
    );

    const model =
      preloaded ||
      (await ajax(
        `/zlb-community/c/${params.category_id}/dashboard.json`
      ).catch(() => this.router.replaceWith("/404")));

    if (model?.community?.category?.id === undefined) {
      return model;
    }

    const category = Category.findById(model.community.category.id);

    if (!category) {
      return model;
    }

    const pinnedTopics = await this.#pinnedTopics(model);
    const [latestTopicList, hotTopicList] = await this.#topicLists(
      category,
      pinnedTopics
    );

    return {
      ...model,
      category,
      pinnedTopics,
      latestTopicList,
      hotTopicList,
    };
  }

  async #pinnedTopics(model) {
    const pinnedTopics = model.pinned_topic_list
      ? TopicListModel.topicsFrom(this.store, model.pinned_topic_list)
      : null;

    if (pinnedTopics?.length) {
      await Topic.applyTransformations(pinnedTopics);
    }

    return pinnedTopics;
  }

  async #topicLists(category, pinnedTopics) {
    const categoryPath = `c/${Category.slugFor(category)}/${category.id}/l`;

    const [latestTopicList, hotTopicList] = await Promise.all([
      findTopicList(this.store, null, `${categoryPath}/latest`),
      findTopicList(this.store, null, `${categoryPath}/hot`),
    ]);

    this.#filterPinnedTopics(latestTopicList, pinnedTopics);
    this.#filterPinnedTopics(hotTopicList, pinnedTopics);

    return [latestTopicList, hotTopicList];
  }

  #filterPinnedTopics(topicList, pinnedTopics) {
    if (!topicList?.topics?.length) {
      return;
    }

    const pinnedTopicIds = new Set(pinnedTopics?.map((topic) => topic.id));

    topicList.set(
      "topics",
      topicList.topics.filter((topic) => !pinnedTopicIds.has(topic.id))
    );
  }

  setupController(controller, model) {
    super.setupController(...arguments);

    if (model.community?.category.id) {
      this.search.searchContext = {
        type: "category",
        id: model.community.category.id,
        category: Category.findById(model.community.category.id),
      };
    } else {
      this.search.searchContext = null;
    }
  }

  deactivate() {
    super.deactivate(...arguments);
    this.search.searchContext = null;
  }
}
