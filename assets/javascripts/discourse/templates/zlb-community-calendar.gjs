import CommunityCalendar from "../components/community-calendar";

export default <template>
  <CommunityCalendar @categoryId={{@controller.model.category.id}} />
</template>
