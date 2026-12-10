import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { Input } from "@ember/component";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { extractError } from "discourse/lib/ajax-error";
import DiscourseURL from "discourse/lib/url";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";

export default class NewCommunity extends Component {
  @service router;

  @tracked name = "";
  @tracked pending = false;
  @tracked error;

  get submitDisabled() {
    return this.pending || !this.name.trim();
  }

  get submitLabel() {
    return this.pending
      ? "zlb_community.new_community.pending"
      : "zlb_community.new_community.title";
  }

  @action
  async submit(event) {
    event.preventDefault();
    if (this.submitDisabled) {
      return;
    }

    this.error = null;
    this.pending = true;
    try {
      const { category_id: categoryId } = await ajax(
        "/zlb-community/new-community.json",
        {
          type: "POST",
          contentType: "application/json",
          data: JSON.stringify({ name: this.name.trim() }),
        }
      );
      if (!Number.isInteger(categoryId) || categoryId < 1) {
        this.error = i18n("zlb_community.new_community.error");
        this.pending = false;
        return;
      }

      if (!this.isDestroying && !this.isDestroyed) {
        // Reload the site bootstrap so the Dashboard and sidebar see the new category.
        DiscourseURL.redirectAbsolute(
          this.router.urlFor("zlbCommunityDashboard", categoryId),
          { replace: true }
        );
      }
    } catch (error) {
      this.error = extractError(
        error,
        i18n("zlb_community.new_community.error")
      );
      this.pending = false;
    }
  }

  <template>
    <section class="zlb-community-create">
      <h1>{{i18n "zlb_community.new_community.title"}}</h1>
      {{#if this.error}}
        <div class="alert alert-error" role="alert">{{this.error}}</div>
      {{/if}}
      <form {{on "submit" this.submit}} aria-busy={{this.pending}}>
        <div class="zlb-community-create__field">
          <label for="zlb-community-name">
            {{i18n "zlb_community.new_community.name"}}
          </label>
          <Input
            id="zlb-community-name"
            @type="text"
            @value={{this.name}}
            required
            disabled={{this.pending}}
          />
        </div>
        <DButton
          class="btn-primary"
          @type="submit"
          @label={{this.submitLabel}}
          @disabled={{this.submitDisabled}}
          @isLoading={{this.pending}}
        />
      </form>
    </section>
  </template>
}
