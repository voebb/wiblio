import Component from "@glimmer/component";
import { service } from "@ember/service";
import moment from "moment";
import DButton from "discourse/components/d-button";
import icon from "discourse/helpers/d-icon";
import Category from "discourse/models/category";
import { i18n } from "discourse-i18n";

export default class EventCard extends Component {
  @service communityCategoryService;

  get startsAt() {
    return moment(this.args.event.starts_at).format("LLL");
  }

  get endsAt() {
    const start = moment(this.args.event.starts_at);
    const end = moment(this.args.event.ends_at);
    return end.isSame(start, "date") ? end.format("LT") : end.format("LLL");
  }

  get lobbyUrl() {
    if (!this.args.event.chat_enabled) {
      return null;
    }
    const category = Category.findById(this.args.event.category_id);
    if (!category) {
      return null;
    }
    const communityCategoryId =
      this.communityCategoryService.communityCategoryIdForCategory(category);
    if (!communityCategoryId) {
      return null;
    }
    return `/zlb-community/c/${communityCategoryId}/event/${this.args.event.id}/lobby`;
  }

  <template>
    <article class="zlb-community-card zlb-community-card--event">
      <h2 class="zlb-community-card--event__title">{{@event.name}}</h2>
      <dl class="icon-info">
        <dt>
          {{icon "clock"}}
          <span class="sr-only">{{i18n "zlb_community.event_card.time"}}</span>
        </dt>
        <dd class="qa-event-card-datetime">
          <time datetime={{@event.starts_at}}>{{this.startsAt}}</time>
          –
          <time datetime={{@event.ends_at}}>{{this.endsAt}}</time>
        </dd>
      </dl>
      {{#if this.lobbyUrl}}
        <DButton
          @href={{this.lobbyUrl}}
          @icon="comment"
          @label="zlb_community.welcome.join_lobby"
          class="btn-primary zlb-community-card__button qa-go-to-lobby"
        />
      {{/if}}
    </article>
  </template>
}
