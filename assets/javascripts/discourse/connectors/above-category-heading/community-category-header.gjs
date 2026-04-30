import Component from "@glimmer/component";
import { service } from "@ember/service";
import CategoryExpander from "../../components/category-expander";

export default class CommunityCategoryHeader extends Component {
  static shouldRender(args, context) {
    return context.siteSettings.zlb_community_enabled;
  }

  @service communityCategoryService;
  @service site;

  get communityCategory() {
    const category = this.args.outletArgs?.category;
    if (!category) {
      return null;
    }
    return this.communityCategoryService.communityCategoryIdForCategory(
      category
    );
  }

  get communityCategorySubcategories() {
    const communityCategoryId = this.communityCategory;

    if (!communityCategoryId) {
      return null;
    }
    return this.site.categoriesByParentId.get(communityCategoryId);
  }

  <template>
    <section class="zlb-community-category-header">
      <CategoryExpander
        @subcategories={{this.communityCategorySubcategories}}
      />
    </section>
  </template>
}
