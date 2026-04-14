import { schedule } from "@ember/runloop";
import { withPluginApi } from "discourse/lib/plugin-api";
import { i18n } from "discourse-i18n";
import AgeConfirmation from "../components/age-confirmation";

export default {
  name: "zlb-age-confirmation",

  initialize() {
    withPluginApi((api) => {
      api.modifyClass("controller:invites.show", {
        pluginId: "zlb-age-confirmation",

        setAgeConfirmed(value) {
          this.ageConfirmed = value;
        },

        get submitDisabled() {
          if (this.existingUserRedeeming) {
            return !this.existingUserCanRedeem;
          }

          return (
            this.emailValidation?.failed ||
            this.usernameValidation?.failed ||
            this.passwordValidation?.failed ||
            this.nameValidation?.failed ||
            this.userFieldsValidation?.failed ||
            !this.ageConfirmed
          );
        },
      });
      api.renderInOutlet("create-account-after-user-fields", AgeConfirmation);

      api.modifyClass("controller:signup", {
        pluginId: "zlb-age-confirmation",

        setAgeConfirmed(value) {
          this.ageConfirmed = value;
        },

        get submitDisabled() {
          return this.formSubmitted || !this.ageConfirmed;
        },
      });

      // inject the checkbox above the submit button since there is no
      // plugin outlet at the moment
      schedule("afterRender", () => {
        const cta = document.querySelector(".invitation-cta");
        if (
          cta &&
          !document.querySelector("[data-zlb-community-age-verification]")
        ) {
          const div = document.createElement("div");
          div.setAttribute("data-zlb-community-age-verification", "true");
          div.innerHTML = `
            <label>
              <input type="checkbox" id="age-verify-checkbox" name="age_confirmation"/>
              ${i18n("zlb_community.age_confirmation.label")}
            </label>
          `;
          cta.parentNode.insertBefore(div, cta);

          const checkbox = div.querySelector("input");
          checkbox.addEventListener("change", (e) => {
            const controller = api.container.lookup("controller:invites.show");
            controller.setAgeConfirmed(e.target.checked);
            controller.notifyPropertyChange("submitDisabled");
          });
        }
      });
    });
  },
};
