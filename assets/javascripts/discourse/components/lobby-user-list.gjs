import { i18n } from "discourse-i18n";
import Badge from "./badge";
import Expander from "./expander";
import UserPillList from "./user-pill-list";

const LobbyUserList = <template>
  <Expander @userList={{true}}>
    <:title>
      <span class="sr-only">{{i18n
          "zlb_community.lobby_user_list.label"
        }}</span>
    </:title>
    <:extra>
      <Badge><:content>{{@users.length}}</:content></Badge>
      {{i18n "zlb_community.lobby_user_list.online"}}
    </:extra>
    <:content>
      <UserPillList @users={{@users}} />
    </:content>
  </Expander>
</template>;

export default LobbyUserList;
