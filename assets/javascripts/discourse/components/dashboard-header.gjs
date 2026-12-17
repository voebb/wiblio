import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { trustHTML } from "@ember/template";
import PluginOutlet from "discourse/components/plugin-outlet";
import lazyHash from "discourse/helpers/lazy-hash";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import DButton from "discourse/ui-kit/d-button";
import DLightDarkImg from "discourse/ui-kit/d-light-dark-img";
import { i18n } from "discourse-i18n";
import Header from "./header.gjs";
import CommunityManagement from "./modal/community-management.gjs";

class DashboardHeader extends Component {
  @service modal;

  get title() {
    return this.args.model?.community?.name;
  }

  get lightImg() {
    return { url: this.args.model?.community?.background_image_url };
  }

  get darkImg() {
    return { url: this.args.model?.community?.background_image_dark_url };
  }

  get subtitle() {
    const description = this.args.model?.community?.description;

    if (description) {
      return trustHTML(description);
    }

    return i18n("zlb_community.header.group_description_fallback");
  }

  @action
  async manage() {
    const {
      category: { id },
      background_image_url: cover,
    } = this.args.model.community;
    try {
      const settings = await ajax(
        "/zlb-community/c/" + id + "/management.json"
      );
      this.modal.show(CommunityManagement, { model: { id, cover, settings } });
    } catch (error) {
      popupAjaxError(error);
    }
  }

  <template>
    <Header
      class="w-community-header--dashboard"
      @subtitle={{this.subtitle}}
      @title={{this.title}}
    >
      <:title>
        {{this.title}}
        {{#if @model.community.can_manage}}
          <PluginOutlet
            @name="wiblio-function-help"
            @outletArgs={{lazyHash
              feature="management"
              categoryId=@model.community.category.id
            }}
          />
        {{/if}}
      </:title>
      <:backgroundImage>
        <DLightDarkImg
          alt=""
          @darkImg={{this.darkImg}}
          @lightImg={{this.lightImg}}
        />
      </:backgroundImage>
      <:actions>
        {{#if @model.community.can_manage}}
          <DButton
            class="btn-default w-manage-community"
            @action={{this.manage}}
            @icon="gear"
            @label="zlb_manage.title"
          />
        {{/if}}
      </:actions>
    </Header>
  </template>
}

export default DashboardHeader;
