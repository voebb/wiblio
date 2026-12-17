# frozen_string_literal: true

describe "Manage categories" do
  fab!(:admin)
  let(:category_page) { PageObjects::Pages::Category.new }
  let(:group_page) { PageObjects::Pages::Group.new }

  before { sign_in(admin) }

  context "with the simplified category creation form" do
    let(:form) { PageObjects::Components::FormKit.new(".form-kit") }

    before do
      if SiteSetting.respond_to?(:enable_simplified_category_creation=)
        SiteSetting.enable_simplified_category_creation = true
      end
    end

    def saved_category(name)
      # Core redirects to the category after creation, older versions open its editor.
      category = nil
      try_until_success do
        category = Category.find_by(name: name)
        expect(category).to be_present
        expect([category.url, "/c/#{category.slug}/edit/general"]).to include(page.current_path)
      end
      category
    end

    it "does not show a community group setting on the category form" do
      category_page.visit_new_category
      click_button("Discussion")

      form.field("name").fill_in("Some Category")

      category_page.toggle_advanced_settings
      find(".edit-category-settings a").click

      expect(page).not_to have_content("Wiblio Community")
      form.field("slug").fill_in("some-category") # bug in Discourse main

      category_page.save_settings

      category = saved_category("Some Category")
      expect(category.custom_fields).to eq({})
    end

    context "with zlb_community plugin enabled" do
      before { enable_current_plugin }

      fab!(:knitters_group) { Fabricate(:group, name: "Tennis-Knitters") }
      fab!(:marx_group) { Fabricate(:group, name: "Marx-Readers") }
      let(:community_group_chooser) do
        PageObjects::Components::SelectKit.new(
          "[data-testid='community-group-settings'] .group-chooser",
        )
      end

      it "allows to set a community group for a category" do
        category_page.visit_new_category
        click_button("Discussion")

        # Create a new category
        form.field("name").fill_in("Knit Category")

        category_page.toggle_advanced_settings
        find(".edit-category-settings a").click

        expect(page).to have_content("Wiblio Community")
        community_group_chooser.select_row_by_name(knitters_group.name)
        form.field("slug").fill_in("knit-category") # bug in Discourse main
        category_page.save_settings

        category = saved_category("Knit Category")
        expect(category.custom_fields).to eq(
          { "zlb_community_community_group_id" => knitters_group.id },
        )
        expect(category.community_group).to eq(knitters_group)

        # Field is pre-filled in the edit form
        category_page.visit_settings(category)
        expect(community_group_chooser).to have_selected_value(knitters_group.id)

        # Can be unset again
        community_group_chooser.clear
        community_group_chooser.collapse_with_escape
        expect(community_group_chooser).to have_no_selection
        category_page.save_settings

        category = Category.find_by(name: "Knit Category")
        expect(category.custom_fields).to eq({})
        expect(category.community_group).to be(nil)

        # Now set a different group
        expect(page).to have_content("Wiblio Community")
        community_group_chooser.select_row_by_name(marx_group.name)
        category_page.save_settings

        category = Category.find_by(name: "Knit Category")
        expect(category.custom_fields).to eq(
          { "zlb_community_community_group_id" => marx_group.id },
        )
        expect(category.community_group).to eq(marx_group)
      end

      it "does not allow to set the same group on multiple categories" do
        Fabricate(
          :category,
          name: "Other Category",
          custom_fields: {
            ZlbCommunity::COMMUNITY_GROUP_ID => knitters_group.id,
          },
        )

        category_page.visit_new_category
        click_button("Discussion")

        form.field("name").fill_in("Knitters Category Copy")

        category_page.toggle_advanced_settings
        find(".edit-category-settings a").click

        expect(page).to have_content("Wiblio Community")
        community_group_chooser.select_row_by_name(knitters_group.name)
        form.field("slug").fill_in("knitters-category-copy") # bug in Discourse main
        category_page.save_settings

        expect(page).to have_content(
          "The community group Tennis-Knitters has already been assigned to the category Other Category. A group can only be assigned to one community at a time.",
        )
        expect(Category.find_by(name: "Knitters Category Copy")).to be(nil)
      end

      it "allow to set another community group after the group was deleted" do
        category =
          Fabricate(
            :category,
            community_group: knitters_group,
            custom_fields: {
              ZlbCommunity::COMMUNITY_GROUP_ID => knitters_group.id,
            },
          )

        group_page.visit(knitters_group)
        group_page.delete_group

        category_page.visit_settings(category)

        expect(page).to have_content("Wiblio Community")
        community_group_chooser.select_row_by_name(marx_group.name)
        category_page.save_settings

        category.reload
        expect(category.custom_fields).to eq(
          { "zlb_community_community_group_id" => marx_group.id },
        )
        expect(category.community_group).to eq(marx_group)
      end
    end
  end

  xcontext "with the legacy category creation form" do
    before { SiteSetting.enable_simplified_category_creation = false }

    it "does not show a community group setting on the category form" do
      category_page.visit_new_category

      category_page.find(".edit-category-tab-general input.category-name").fill_in(
        with: "New Category",
      )

      category_page.click_setting_tab("settings")
      expect(page).not_to have_content("Wiblio Community")
      expect(page).not_to have_css(".community-group-setting")
      category_page.save_settings

      expect(page).to have_current_path("/c/new-category/edit/general")

      category = Category.find_by(name: "New Category")
      expect(category.custom_fields).to eq({})
    end

    context "with the zlb_community plugin enabled" do
      before { enable_current_plugin }

      fab!(:knitters_group) { Fabricate(:group, name: "Tennis-Knitters") }
      fab!(:marx_group) { Fabricate(:group, name: "Marx-Readers") }
      let(:community_group_chooser) { PageObjects::Components::SelectKit.new(".group-chooser") }

      it "allows to set a community group when creating a category" do
        category_page.visit_new_category

        category_page.find(".edit-category-tab-general input.category-name").fill_in(
          with: "New Category",
        )

        category_page.click_setting_tab("settings")
        within(".community-group-setting") do
          expect(page).to have_css("h3", text: "Wiblio Community")
          community_group_chooser.select_row_by_name(knitters_group.name)
        end
        category_page.save_settings

        expect(page).to have_current_path("/c/new-category/edit/general")

        category = Category.find_by(name: "New Category")
        expect(category.custom_fields).to eq(
          { "zlb_community_community_group_id" => knitters_group.id },
        )

        # Edit the category
        # change group
        category_page.click_setting_tab("settings")
        within(".community-group-setting") do
          expect(page).to have_css("h3", text: "Wiblio Community")
          community_group_chooser.select_row_by_name(marx_group.name)
        end
        category_page.save_settings

        category = Category.find_by(name: "New Category")
        expect(category.custom_fields).to eq(
          { "zlb_community_community_group_id" => marx_group.id },
        )

        # Unset the group
        category_page.click_setting_tab("general")
        category_page.find(".edit-category-tab-general input.category-name").fill_in(
          with: "Orphaned Category",
        )
        category_page.click_setting_tab("settings")
        within(".community-group-setting") do
          expect(page).to have_css("h3", text: "Wiblio Community")
          community_group_chooser.clear
        end
        category_page.save_settings

        category = Category.find_by(name: "Orphaned Category")
        expect(category.custom_fields).to eq({})
      end

      it "does not allow to set the same group on multiple cateogries" do
        Fabricate(
          :category,
          name: "Other Category",
          custom_fields: {
            ZlbCommunity::COMMUNITY_GROUP_ID => knitters_group.id,
          },
        )

        category_page.visit_new_category

        category_page.find(".edit-category-tab-general input.category-name").fill_in(
          with: "Knitters Category Copy",
        )

        category_page.click_setting_tab("settings")
        within(".community-group-setting") do
          expect(page).to have_css("h3", text: "Wiblio Community")
          community_group_chooser.select_row_by_name(knitters_group.name)
        end
        category_page.save_settings

        expect(page).to have_content(
          "The community group Tennis-Knitters has already been assigned to the category Other Category. A group can only be assigned to one community at a time.",
        )
        expect(Category.find_by(name: "Knitters Category Copy")).to be(nil)
      end
    end
  end
end
