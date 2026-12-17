# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe "Community wiki translations" do
  include_context "with separately moderated communities"

  fab!(:author) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:topic) { Fabricate(:topic, category: root, user: author, locale: "de") }
  fab!(:opening) { Fabricate(:post, topic:, user: author, locale: "de", wiki: true) }
  let(:topic_page) { PageObjects::Pages::Topic.new }
  let(:composer) { PageObjects::Components::Composer.new }
  let(:languages) { PageObjects::Components::SelectKit.new(".translation-selector-dropdown") }

  it "saves a translated wiki opening post and its title as a regular editor" do
    members.add(author)
    SiteSetting.content_localization_enabled = true
    SiteSetting.content_localization_supported_locales = "de|en"
    SiteSetting.content_localization_allowed_groups = "1|2"
    SiteSetting.edit_wiki_post_allowed_groups = "1|2|10"
    SiteSetting.post_menu =
      "read|like|copyLink|flag|edit|addTranslation|bookmark|delete|admin|reply"
    SiteSetting.post_menu_hidden_items = "flag|bookmark|edit|addTranslation|delete|admin"
    sign_in(member)
    topic_page.visit_topic(topic)
    topic_page.expand_post_actions(opening)
    topic_page.click_post_action_button(opening, :add_translation)
    find(".update-translations-menu__add .post-action-menu__add-translation").click
    expect(composer).to be_opened
    languages.expand
    languages.select_row_by_value("en")
    find("#translated-topic-title").fill_in(with: "Books for the next meeting")
    composer.fill_content("Please add your favourite books to this list.")
    composer.submit
    expect(composer).to be_closed
    expect(page).to have_text(I18n.t("js.post.localizations.success"))
  end
end
