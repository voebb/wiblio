import { array } from "@ember/helper";
import { LinkTo } from "@ember/routing";
import DButton from "discourse/components/d-button";
import DModal from "discourse/components/d-modal";
import { i18n } from "discourse-i18n";

const LeaveLobbyModal = <template>
  <DModal
    @closeModal={{@closeModal}}
    @title={{i18n "zlb_community.chat.leave.title"}}
    @dismissable={{false}}
  >
    <:body>
      {{i18n "zlb_community.chat.leave.body"}}
    </:body>
    <:footer>
      <DButton
        @action={{@closeModal}}
        @label="zlb_community.chat.leave.cancel"
        class="btn-flat"
      />
      <LinkTo
        @route="topic"
        @models={{array @model.topic.slug @model.topic.id}}
        class="btn btn-primary qa-leave-lobby-confirm"
      >
        {{i18n "zlb_community.chat.leave.confirm"}}
      </LinkTo>
    </:footer>
  </DModal>
</template>;

export default LeaveLobbyModal;
