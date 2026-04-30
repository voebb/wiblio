import Component from "@glimmer/component";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import icon from "discourse/helpers/d-icon";
import hideApplicationHeaderButtons from "discourse/helpers/hide-application-header-buttons";
import hideApplicationSidebar from "discourse/helpers/hide-application-sidebar";
import { i18n } from "discourse-i18n";
import EventCard from "../components/event-card";
import Header from "../components/header";

class Messages extends Component {
  @service currentUser;

  <template>
    <div class="rich-text">
      <p>{{i18n "zlb_community.welcome.message"}}</p>
      {{#unless this.currentUser.email_confirmed}}
        <p>{{i18n "zlb_community.welcome.email_message"}}</p>
      {{/unless}}
    </div>
  </template>
}

const EventList = <template>
  {{#if @events.length}}
    <p class="alert alert-info">
      {{i18n "zlb_community.welcome.events_prompt"}}
    </p>
    <ul role="list" class="qa-welcome-events">
      {{#each @events as |event|}}
        <li>
          <EventCard @event={{event}} />
        </li>
      {{/each}}
    </ul>
  {{/if}}
</template>;

export default <template>
  {{hideApplicationSidebar}}
  {{hideApplicationHeaderButtons "search" "menu"}}
  <section class="container invites-show zlb-community-stack">
    <Header
      @title={{i18n "zlb_community.welcome.title"}}
      @subtitle={{i18n
        "zlb_community.welcome.community_name"
        name=@model.community.name
      }}
    />
    <Messages />
    <EventList @events={{@model.events}} />
    <LinkTo
      @route="zlbCommunityDashboard"
      @model={{@model.community.category_id}}
      class="btn btn-link"
    >
      {{icon "arrow-right"}}
      {{i18n "zlb_community.welcome.community_link"}}
    </LinkTo>
  </section>
</template>
