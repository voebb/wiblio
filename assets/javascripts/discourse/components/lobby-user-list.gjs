import { i18n } from "discourse-i18n";
import Badge from "./badge";
import Expander from "./expander";
import UserPill from "./user-pill";
import UserPillList from "./user-pill-list";

const LobbyUserList = <template>
  <Expander
    @userList={{true}}
    @accessibleTitle={{i18n "zlb_community.lobby_user_list.label"}}
  >
    <:title>
      <UserPill
        @action={{@action}}
        @user={{@user}}
        class="qa-current-user-pill"
      />
    </:title>
    <:extra>
      <Badge><:content>{{if @users @users.length 0}}</:content></Badge>
      {{i18n "zlb_community.lobby_user_list.online"}}
    </:extra>
    <:content>
      <UserPillList @users={{@users}} @action={{@action}} @user={{@user}} />
    </:content>
  </Expander>
</template>;

export default LobbyUserList;
