import icon from "discourse/helpers/d-icon";
import { i18n } from "discourse-i18n";

const Expander = <template>
  <details
    class="w-community-expander
      {{if @userList 'w-community-expander--user-list'}}"
    ...attributes
  >
    <summary class="w-community-expander__summary">
      <span class="w-community-expander__title">
        {{yield to="title"}}
      </span>
      {{#if @accessibleTitle}}
        <span
          class="qa-expander-accessible-title sr-only"
        >{{@accessibleTitle}}</span>
      {{/if}}
      <span
        class="w-community-expander__state w-community-expander__state--expanded"
      >
        {{yield to="extra"}}
        <span class={{if @userList "sr-only"}}>{{i18n
            "zlb_community.expander.collapse"
          }}</span>
        {{icon "d-drop-expanded"}}
      </span>
      <span
        class="w-community-expander__state w-community-expander__state--collapsed"
      >
        {{yield to="extra"}}
        <span class={{if @userList "sr-only"}}>{{i18n
            "zlb_community.expander.expand"
          }}</span>
        {{icon "d-drop-collapsed"}}
      </span>
    </summary>
    <div class="w-community-expander__content">
      {{yield to="content"}}
    </div>
  </details>
</template>;

export default Expander;
