import { eq } from "discourse/truth-helpers";
import UserPill from "./user-pill";

const UserPillList = <template>
  {{#if @users}}
    <ul class="zlb-community-user-pill-list" role="list" ...attributes>
      {{#each @users as |user|}}
        <li>
          <UserPill
            @user={{user}}
            @size="medium"
            @action={{if (eq @user.id user.id) @action}}
          />
        </li>
      {{/each}}
    </ul>
  {{/if}}
</template>;

export default UserPillList;
