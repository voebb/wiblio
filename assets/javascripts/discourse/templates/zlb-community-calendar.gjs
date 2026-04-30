import { i18n } from "discourse-i18n";
import CommunityCalendar from "../components/community-calendar";
import Header from "../components/header";

export default <template>
  <div class="zlb-community-stack">
    <Header @title={{i18n "zlb_community.calendar.title"}} />
    <CommunityCalendar @categoryId={{@controller.model.category.id}} />
  </div>
</template>
