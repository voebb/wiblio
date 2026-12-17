# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe "Community post visibility" do
  include_context "with separately moderated communities"

  fab!(:manager, :active_user)
  fab!(:topic) { Fabricate(:topic, category: root, user: member) }
  fab!(:opening) { Fabricate(:post, topic:, user: member) }
  fab!(:reply) { Fabricate(:post, topic:, user: member) }
  let(:topic_page) { PageObjects::Pages::Topic.new }
  let(:dialog) { PageObjects::Components::Dialog.new }

  before do
    mods.add(manager)
    SiteSetting.hidden_post_visible_groups = "1|2"
  end

  it "lets a category moderator hide a reply, read it and show it again" do
    sign_in(manager)
    topic_page.visit_topic(topic)
    topic_page.expand_post_actions(reply)
    within("#post_2") { find(".wiblio-post-visibility[title='Hide post']").click }
    expect(dialog).to have_content(I18n.t("js.zlb_manage.confirm_hide"))
    dialog.click_yes
    expect(page).to have_css("#post_2 .cooked", text: I18n.t("zlb_community.hidden_by_moderator"))
    within("#post_2") { find(".expand-hidden").click }
    expect(page).to have_css("#post_2 .cooked", text: reply.raw)
    topic_page.expand_post_actions(reply)
    within("#post_2") { find(".wiblio-post-visibility[title='Unhide post']").click }
    dialog.click_yes
    expect(page).to have_no_css(".post-hidden #post_2")
    expect(page).to have_css("#post_2 .cooked", text: reply.raw)
  end

  it "warns before removing a topic from lists and allows cancellation" do
    sign_in(manager)
    topic_page.visit_topic(topic)
    topic_page.expand_post_actions(opening)
    within("#post_1") { find(".wiblio-post-visibility").click }
    expect(dialog).to have_content(I18n.t("js.zlb_manage.confirm_hide_topic"))
    dialog.click_no
    expect(dialog).to be_closed
    expect(page).to have_css("#post_1 .cooked", text: opening.raw)
  end

  it "leaves the action out of the regular member menu" do
    sign_in(member)
    topic_page.visit_topic(topic)
    topic_page.expand_post_actions(reply)
    expect(page).to have_no_css(".wiblio-post-visibility", visible: :all)
  end
end
