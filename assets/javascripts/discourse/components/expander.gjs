import icon from "discourse/helpers/d-icon";
import { i18n } from "discourse-i18n";

const Expander = <template>
  <details class="zlb-community-expander" ...attributes>
    <summary class="zlb-community-expander__summary">
      <span class="zlb-community-expander__title">{{@title}}</span>
      <span
        class="zlb-community-expander__state zlb-community-expander__state--expanded"
      >
        {{i18n "zlb_community.expander.collapse"}}
        {{icon "d-drop-expanded"}}
      </span>
      <span
        class="zlb-community-expander__state zlb-community-expander__state--collapsed"
      >
        {{i18n "zlb_community.expander.expand"}}
        {{icon "d-drop-collapsed"}}
      </span>
    </summary>
    <div class="zlb-community-expander__content">
      {{yield to="content"}}
    </div>
  </details>
</template>;

export default Expander;
