# frozen_string_literal: true

RSpec.describe "Category Page" do
  fab!(:group)
  fab!(:user)
  fab!(:category) do
    Fabricate(:category, custom_fields: { zlb_community_community_group_id: group.id })
  end
  let(:community) { ZlbCommunity::CategoryCommunityGroup.create!(category: category, group: group) }

  before { community }

  context "with zlb_community plugin enabled" do
    before do
      enable_current_plugin
      sign_in(user)
    end

    context "with subcategories" do
      fab!(:subcategory1) do
        Fabricate(:category, name: "Subcategory 1", parent_category_id: category.id)
      end
      fab!(:subcategory2) do
        Fabricate(:category, name: "Subcategory 2", parent_category_id: category.id)
      end

      it "refreshes post counts when the category list is reopened" do
        group.add(user)
        topic = Fabricate(:topic, category: subcategory1)
        Fabricate(:post, topic:)
        Fabricate(:post, topic: Fabricate(:topic, category: category))
        subcategory1.update_column(:post_count, 17)
        visit "/c/#{category.id}"

        toggle = ".w-community-expander__summary"
        posts = ".w-community-category-box__posts"
        find(toggle).click
        expect(page).to have_css(posts, text: "Posts 1", exact_text: true)
        expect(page).to have_css(posts, text: "Posts 0", exact_text: true)
        find(toggle).click
        expect(page).to have_no_css(posts)
        Fabricate(:post, topic:)
        find(toggle).click
        expect(page).to have_css(posts, text: "Posts 2", exact_text: true)
      end

      it "renders the category expander" do
        visit "/c/#{category.id}"
        expect(page).to have_css(".w-community-category-header")
        expect(page).to have_css(".qa-header-title", text: "FORUM")
        find(".w-community-expander__summary").click
        expect(page).to have_css(".w-community-expander__content")
        expect(page).to have_css(
          "#zlb-category-button-name-#{subcategory1.id}",
          text: "Subcategory 1",
        )
        expect(page).to have_css(
          "#zlb-category-button-name-#{subcategory2.id}",
          text: "Subcategory 2",
        )

        # Subcategory navigation selector
        expect(page).to have_no_css(".category-breadcrumb__category-selector")
        expect(page).to have_css(".category-breadcrumb__subcategory-selector")
        find(".category-breadcrumb__subcategory-selector").click
        expect(all(".category-row.select-kit-row").map { |r| r.text }).to eq(
          [I18n.t("js.categories.no_subcategories"), subcategory1.name, subcategory2.name],
        )

        # Change subcategory
        find(".w-community-category-button", text: "Subcategory 1").click
        expect(page).to have_current_path(
          "/c/#{category.slug}/#{subcategory1.slug}/#{subcategory1.id}",
        )

        expect(page).to have_css(".w-community-category-header")
        expect(page).to have_css(".qa-header-title", text: "SUBCATEGORY 1")
        expect(page).to have_css(".w-community-expander__content")
        expect(page).to have_css(
          "#zlb-category-button-name-#{subcategory1.id}",
          text: "Subcategory 1",
        )
        expect(page).to have_css(
          "#zlb-category-button-name-#{subcategory2.id}",
          text: "Subcategory 2",
        )

        expect(page).to have_no_css(".category-breadcrumb__category-selector")
        expect(page).to have_css(".category-breadcrumb__subcategory-selector")

        find(".w-community-category-button", text: "Subcategory 2").click
        expect(page).to have_current_path(
          "/c/#{category.slug}/#{subcategory2.slug}/#{subcategory2.id}",
        )
      end

      context "with 3 levels of category nesting" do
        fab!(:district_category) { Fabricate(:category, name: "Neukölln") }

        before do
          SiteSetting.max_category_nesting = 3
          category.parent_category_id = district_category.id
          category.save!
        end

        it "renders the subcategories in the category selector" do
          visit "/c/#{category.id}"

          # Subcategory navigation selector
          expect(page).to have_no_css(".category-breadcrumb__category-selector")
          expect(page).to have_css(".category-breadcrumb__subcategory-selector")
          find(".category-breadcrumb__subcategory-selector").click
          expect(all(".category-row.select-kit-row").map { |r| r.text }).to eq(
            [I18n.t("js.categories.no_subcategories"), subcategory1.name, subcategory2.name],
          )
        end
      end
    end

    context "with no subcategories" do
      it "does not render the category expander or selector" do
        visit "/c/#{category.id}"
        expect(page).to have_css(".w-community-category-header")
        expect(page).to have_no_css(".w-community-expander")
        expect(page).to have_no_css(".category-breadcrumb__category-selector")
        expect(page).to have_no_css(".category-breadcrumb__subcategory-selector")
      end
    end

    context "when visiting a non community category" do
      fab!(:other_category) { Fabricate(:category, name: "Other Category") }

      it "does not render the category header" do
        visit "/c/#{other_category.id}"
        expect(page).to have_no_css(".w-community-category-header")
        expect(page).to have_css(".category-breadcrumb__category-selector")
      end
    end
  end

  context "with zlb_community plugin disabled" do
    before { sign_in(user) }

    it "does not render the category header" do
      visit "/c/#{category.id}"
      expect(page).to have_no_css(".w-community-category-header")
    end

    it "does not hide the category breadcrumb" do
      visit "/c/#{category.id}"
      expect(page).to have_css(".category-breadcrumb__category-selector")
    end
  end
end
