import icon from "discourse/helpers/d-icon";
import { i18n } from "discourse-i18n";

const Expander = <template>
  <details
    class="zlb-community-expander
      {{if @userList 'zlb-community-expander--user-list'}}"
    ...attributes
  >
    <summary class="zlb-community-expander__summary">
      <span class="zlb-community-expander__title">
        {{yield to="title"}}
      </span>
      {{#if @accessibleTitle}}
        <span
          class="qa-expander-accessible-title sr-only"
        >{{@accessibleTitle}}</span>
      {{/if}}
      <span
        class="zlb-community-expander__state zlb-community-expander__state--expanded"
      >
        {{yield to="extra"}}
        <span class={{if @userList "sr-only"}}>{{i18n
            "zlb_community.expander.collapse"
          }}</span>
        {{icon "d-drop-expanded"}}
      </span>
      <span
        class="zlb-community-expander__state zlb-community-expander__state--collapsed"
      >
        {{yield to="extra"}}
        <span class={{if @userList "sr-only"}}>{{i18n
            "zlb_community.expander.expand"
          }}</span>
        {{icon "d-drop-collapsed"}}
      </span>
    </summary>
    <div class="zlb-community-expander__content">
      {{yield to="content"}}
    </div>
  </details>
</template>;

export default Expander;
