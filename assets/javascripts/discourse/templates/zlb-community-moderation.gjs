import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DEmptyState from "discourse/ui-kit/d-empty-state";
import { i18n } from "discourse-i18n";

export default class CommunityModeration extends Component {
  @service router;

  @action
  refresh() {
    return this.router.refresh("zlbCommunityModeration");
  }

  <template>
    <h1>{{i18n "zlb_community.sidebar.review"}}</h1>
    <DEmptyState
      @ctaAction={{this.refresh}}
      @ctaIcon="rotate"
      @ctaLabel={{i18n "refresh"}}
      @icon="flag"
      @title={{i18n "zlb_community.sidebar.review_empty"}}
    />
  </template>
}
