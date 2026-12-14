import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { Input } from "@ember/component";
import { action } from "@ember/object";
import { extractError } from "discourse/lib/ajax-error";
import getURL from "discourse/lib/get-url";
import { eq, not } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";
import communityRequest from "../../lib/community-request.js";
import CommunitySelect from "../community-select.gjs";

export default class CommunityPost extends Component {
  @tracked busy = false;
  @tracked error;
  @tracked operation = this.args.model.post.locked ? "unlock" : "lock";
  @tracked username = "";
  @tracked date = "";
  @tracked confirmed = false;

  get postOperations() {
    const { post, history } = this.args.model;
    const choices = [post.locked ? "unlock" : "lock"];
    if (history.can_unhide) {
      choices.push("unhide");
    }
    if (history.can_transfer) {
      choices.push("owner");
    }
    choices.push("rebake", "reset", "timer", "cancel_timer");
    if (post.post_number === 1) {
      choices.push("timestamp");
    }
    return choices.map((id) => ({ id, name: i18n("zlb_manage." + id) }));
  }

  get entries() {
    return this.args.model.history.events.map((event) => ({
      actor: event.actor,
      label: i18n("zlb_manage." + event.operation),
      time: new Date(event.at).toLocaleString(),
    }));
  }

  get history() {
    return getURL(
      "/review?topic_id=" + this.args.model.post.topic_id + "&status=all"
    );
  }

  get pendingFlags() {
    return getURL(
      "/review?topic_id=" + this.args.model.post.topic_id + "&status=pending"
    );
  }

  get hasDate() {
    return ["timer", "timestamp"].includes(this.operation);
  }

  get ready() {
    return (
      !this.busy &&
      this.confirmed &&
      (this.operation !== "owner" || this.username.trim()) &&
      (!this.hasDate || this.date)
    );
  }

  @action
  select(operation) {
    this.operation = operation;
    this.confirmed = false;
    this.date = "";
    this.error = null;
  }

  @action
  async apply() {
    if (!this.ready) {
      return;
    }
    const post = this.args.model.post;
    this.busy = true;
    try {
      await communityRequest("posts/" + post.id + "/moderation", {
        operation: this.operation,
        topic_id: post.topic_id,
        author_id: post.user_id,
        username: this.username.trim(),
        timestamp: this.hasDate
          ? Math.floor(new Date(this.date).getTime() / 1000)
          : undefined,
      });
      window.location.reload();
    } catch (error) {
      this.error = extractError(error);
      this.busy = false;
    }
  }

  <template>
    <DModal
      class="w-manager"
      @closeModal={{@closeModal}}
      @title={{i18n "zlb_manage.post"}}
    >
      <:body>
        <div class="w-manager__fields">
          <details class="w-manager__history">
            <summary>{{i18n "zlb_manage.history"}}</summary>
            {{#each this.entries as |entry|}}
              <div>{{entry.time}} · {{entry.actor}} · {{entry.label}}</div>
            {{else}}
              <small>{{i18n "zlb_manage.empty_history"}}</small>
            {{/each}}
            {{#if @model.history.reviews}}
              <a href={{this.history}}>{{i18n "zlb_manage.reviews"}}</a>
            {{/if}}
          </details>
          {{#if @model.history.pending}}
            <a href={{this.pendingFlags}}>{{i18n "zlb_manage.flags"}}</a>
          {{/if}}
          <strong>{{i18n
              "zlb_manage.author"
              username=@model.post.username
              number=@model.post.post_number
            }}</strong>
          <CommunitySelect
            @content={{this.postOperations}}
            @label="zlb_manage.operation"
            @onChange={{this.select}}
            @value={{this.operation}}
          />
          {{#if (eq this.operation "owner")}}
            <label>{{i18n "zlb_manage.new_owner"}}<Input
                autocomplete="off"
                @type="text"
                @value={{this.username}}
              /></label>
            <small>{{i18n "zlb_manage.owner_hint"}}</small>
          {{/if}}
          {{#if this.hasDate}}
            <label>{{i18n "zlb_manage.date"}}<Input
                @type="datetime-local"
                @value={{this.date}}
              /></label>
            {{#if (eq this.operation "timestamp")}}
              <small>{{i18n "zlb_manage.date_hint"}}</small>
            {{/if}}
          {{/if}}
          <label class="w-manager__check"><Input
              @checked={{this.confirmed}}
              @type="checkbox"
            />{{i18n "zlb_manage.confirm"}}</label>
          <DButton
            class="btn-primary"
            @action={{this.apply}}
            @disabled={{not this.ready}}
            @label="zlb_manage.apply"
          />
          {{#if this.error}}<div
              class="alert alert-error"
              role="alert"
            >{{this.error}}</div>{{/if}}
        </div>
      </:body>
    </DModal>
  </template>
}
