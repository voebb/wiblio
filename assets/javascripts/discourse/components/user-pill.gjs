import UserLink from "discourse/components/user-link";
import avatar from "discourse/helpers/avatar";
import formatUsername from "discourse/helpers/format-username";

const UserPill = <template>
  <UserLink @user={{@user}} class="zlb-community-user-pill">
    {{avatar @user imageSize="medium" hideTitle=true}}
    <div class="zlb-community-user-pill__details">
      <span class="zlb-community-user-pill__username">
        {{formatUsername @user.username}}
      </span>
      {{#if @user.name}}
        <span class="zlb-community-user-pill__name">
          {{@user.name}}
        </span>
      {{/if}}
    </div>
  </UserLink>
</template>;

export default UserPill;
