import Component from "@glimmer/component";
import { trustHTML } from "@ember/template";
import LightDarkImg from "discourse/components/light-dark-img";
import { i18n } from "discourse-i18n";
import Header from "../components/header";

class DashboardHeader extends Component {
  get title() {
    return this.args.model.community?.name;
  }

  get lightImg() {
    return { url: this.args.model.community?.background_image_url };
  }

  get darkImg() {
    return { url: this.args.model.community?.background_image_dark_url };
  }

  get subtitle() {
    const description = this.args.model.community?.description;

    if (description) {
      return trustHTML(description);
    }

    return i18n("zlb_community.header.group_description_fallback");
  }

  <template>
    <Header
      class="zlb-community-header--dashboard"
      @title={{this.title}}
      @subtitle={{this.subtitle}}
    >
      <:backgroundImage>
        <LightDarkImg
          @lightImg={{this.lightImg}}
          @darkImg={{this.darkImg}}
          alt=""
        />
      </:backgroundImage>
    </Header>
  </template>
}

export default DashboardHeader;
