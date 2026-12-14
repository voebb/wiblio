import { hash } from "@ember/helper";
import ComboBox from "discourse/select-kit/components/combo-box";
import { i18n } from "discourse-i18n";

export default <template>
  <div class="w-manager__field">
    <div class="w-manager__select-heading">
      <span class="w-manager__label">{{i18n @label}}</span>
      {{#if @hint}}<small>{{@hint}}</small>{{/if}}
    </div>
    <ComboBox
      @content={{@content}}
      @onChange={{@onChange}}
      @options={{hash headerAriaLabel=(i18n @label)}}
      @value={{@value}}
    />
  </div>
</template>
