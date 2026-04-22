import Component from "@glimmer/component";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import WelcomeHeader from "discourse/components/welcome-header";
import icon from "discourse/helpers/d-icon";
import hideApplicationHeaderButtons from "discourse/helpers/hide-application-header-buttons";
import hideApplicationSidebar from "discourse/helpers/hide-application-sidebar";
import { i18n } from "discourse-i18n";
import EventCard from "../components/event-card";

class EmailMessage extends Component {
  @service currentUser;

  <template>
    {{#unless this.currentUser.email_confirmed}}
      <p>{{i18n "zlb_community.welcome.email_message"}}</p>
    {{/unless}}
  </template>
}

export default <template>
  {{hideApplicationSidebar}}
  {{hideApplicationHeaderButtons "search" "menu"}}
  <section class="zlb-community-welcome-page">
    <div class="container invites-show">
      <WelcomeHeader @header={{i18n "zlb_community.welcome.title"}} />
      <h2>{{i18n
          "zlb_community.welcome.community_name"
          name=@model.category.name
        }}</h2>
      <p>{{i18n "zlb_community.welcome.message"}}</p>
      <EmailMessage />
      {{#if @model.events.length}}
        <p class="alert alert-info zlb-community-events-prompt">
          {{i18n "zlb_community.welcome.events_prompt"}}
        </p>
        <ul class="zlb-community-welcome-events qa-welcome-events">
          {{#each @model.events as |event|}}
            <li>
              <EventCard @event={{event}} />
            </li>
          {{/each}}
        </ul>
      {{/if}}
      <LinkTo
        @route="zlbCommunityDashboard"
        @model={{@model.category.id}}
        class="btn btn-link"
      >
        {{icon "arrow-right"}}
        {{i18n "zlb_community.welcome.community_link"}}
      </LinkTo>
    </div>
  </section>
</template>
