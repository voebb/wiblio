import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import { i18n } from "discourse-i18n";

export default class AgeConfirmation extends Component {
  @tracked checked = false;

  @action
  toggle(event) {
    this.checked = event.target.checked;
    const owner = getOwner(this);
    const controller = owner.lookup("controller:signup");
    controller.setAgeConfirmed(event.target.checked);
    controller.notifyPropertyChange("submitDisabled");
  }

  <template>
    <label ...attributes>
      <input
        type="checkbox"
        checked={{this.checked}}
        {{on "change" this.toggle}}
      />
      {{i18n "zlb_community.age_confirmation.label"}}
    </label>
  </template>
}
