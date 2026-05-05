import Component from "@glimmer/component";
import { service } from "@ember/service";
import { i18n } from "discourse-i18n";
import CategoryExpander from "../../components/category-expander";
import CategoryIcon from "../../components/category-icon";
import Header from "../../components/header";

export default class CommunityCategoryHeader extends Component {
  static shouldRender(args, context) {
    return context.siteSettings.zlb_community_enabled;
  }

  @service communityCategoryService;
  @service site;

  get communityCategoryId() {
    const category = this.args.outletArgs?.category;
    if (!category) {
      return null;
    }
    return this.communityCategoryService.communityCategoryIdForCategory(
      category
    );
  }

  get communityCategorySubcategories() {
    const communityCategoryId = this.communityCategoryId;

    if (!communityCategoryId) {
      return null;
    }
    return this.site.categoriesByParentId.get(communityCategoryId);
  }

  get isParentCommunityCategory() {
    const category = this.args.outletArgs?.category;
    const communityCategoryId = this.communityCategoryId;
    return communityCategoryId === category.id;
  }

  <template>
    {{#if this.communityCategoryId}}
      <section class="zlb-community-category-header zlb-community-stack">
        <Header>
          <:title>
            {{#if this.isParentCommunityCategory}}
              {{i18n "zlb_community.category.title"}}
            {{else}}
              <CategoryIcon @category={{@outletArgs.category}} />
              {{@outletArgs.category.name}}
            {{/if}}
          </:title>
        </Header>
        <CategoryExpander
          @subcategories={{this.communityCategorySubcategories}}
        />
      </section>
    {{/if}}
  </template>
}
