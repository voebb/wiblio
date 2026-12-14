import Component from "@glimmer/component";
import { service } from "@ember/service";
import { i18n } from "discourse-i18n";
import CategoryExpander from "../../components/category-expander";
import CategoryIcon from "../../components/category-icon";
import Header from "../../components/header";

export default class CommunityCategoryHeader extends Component {
  static shouldRender(args, context, owner) {
    if (!context.siteSettings.zlb_community_enabled) {
      return false;
    }

    const routeName = owner.lookup("service:router").currentRouteName;
    return (
      routeName.startsWith("discovery.") &&
      routeName.toLowerCase().includes("category")
    );
  }

  @service communityCategoryService;
  @service site;
  @service router;

  get category() {
    return this.router.currentRoute?.attributes?.category;
  }

  get communityCategoryId() {
    const category = this.category;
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
    const category = this.category;
    const communityCategoryId = this.communityCategoryId;
    return communityCategoryId === category.id;
  }

  <template>
    {{#if this.communityCategoryId}}
      <section class="w-community-category-header w-community-stack">
        <Header>
          <:title>
            {{#if this.isParentCommunityCategory}}
              {{i18n "zlb_community.category.title"}}
            {{else}}
              <CategoryIcon @category={{this.category}} />
              {{this.category.name}}
            {{/if}}
          </:title>
        </Header>
        <CategoryExpander
          @communityCategoryId={{this.communityCategoryId}}
          @currentCategoryId={{this.category.id}}
          @subcategories={{this.communityCategorySubcategories}}
        />
      </section>
    {{/if}}
  </template>
}
