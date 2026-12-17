# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe "Use community emojis" do
  include_context "with separately moderated communities"

  let(:emojis) { PageObjects::Pages::CommunityEmojis.new }
  let(:topic_page) { PageObjects::Pages::Topic.new }
  let(:composer) { PageObjects::Components::Composer.new }

  before do
    SiteSetting.enable_emoji = true
    mods.add(member)
    if SiteSetting.respond_to?(:enable_composer_picker_and_rich_chat=)
      SiteSetting.enable_composer_picker_and_rich_chat = false
    end
    member.user_option.update!(composition_mode: UserOption.composition_mode_types[:markdown])
    sign_in(member)
  end

  it "lets a moderator upload an emoji, use it in a child topic and remove it" do
    emojis.open_manager(root)
    emojis.upload("leseeule", File.absolute_path(file_from_fixtures("logo.jpg")))
    expect(emojis).to have_entry(":leseeule:")

    topic_page.visit_topic_and_open_composer(child_post.topic)
    composer.fill_content("Unsere neue Leseeule ist da! ")
    emojis.open_picker
    expect(emojis).to have_community_section(":leseeule:")
    emojis.show_section
    expect(emojis).to have_visible_option(":leseeule:")
    emojis.pick(":leseeule:")
    expect(emojis).to have_preview(":leseeule:")
    composer.create
    expect(emojis).to have_post_image(":leseeule:")
    page.refresh
    expect(emojis).to have_post_image(":leseeule:")

    emojis.open_manager(root)
    emojis.delete(":leseeule:")
    expect(emojis).to have_no_entries
    topic_page.visit_topic(child_post.topic)
    expect(emojis).to have_plain_shortcode(":leseeule:")
  end

  it "lets members use the combined picker in the rich editor" do
    if SiteSetting.respond_to?(:enable_composer_picker_and_rich_chat=)
      SiteSetting.enable_composer_picker_and_rich_chat = true
    end
    member.user_option.update!(composition_mode: UserOption.composition_mode_types[:rich])
    emojis.open_manager(root)
    emojis.upload("leseeule", File.absolute_path(file_from_fixtures("logo.jpg")))
    expect(emojis).to have_entry(":leseeule:")

    mods.remove(member)
    topic_page.visit_topic_and_open_composer(child_post.topic)
    composer.rich_editor.send_keys("Meine Lieblingsbibliothek ")
    emojis.open_picker
    emojis.search("LeseEule")
    expect(emojis).to have_visible_option(":leseeule:")
    emojis.pick(":leseeule:")
    expect(composer.rich_editor).to have_text(":leseeule:")
    composer.submit
    expect(emojis).to have_post_image(":leseeule:")
  end

  it "fits long emoji names and controls on a phone", mobile: true do
    emojis.open_manager(root)
    name = "eule" * 8
    emojis.upload(name, File.absolute_path(file_from_fixtures("logo.jpg")))
    expect(emojis).to have_entry(":#{name}:")
    expect(emojis.fits_on_screen?).to be(true)

    topic_page.visit_topic_and_open_composer(child_post.topic)
    emojis.open_picker
    emojis.show_section
    expect(emojis).to have_visible_option(":#{name}:")
  end

  it "keeps the same shortcode as text when a member reads another community" do
    other_members.add(member)
    emojis.open_manager(root)
    emojis.upload("leseeule", File.absolute_path(file_from_fixtures("logo.jpg")))
    expect(emojis).to have_entry(":leseeule:")
    other_post =
      Fabricate(:post, topic: Fabricate(:topic, category: other), raw: "Das ist unsere :leseeule:")
    topic_page.visit_topic(other_post.topic)
    expect(emojis).to have_plain_shortcode(":leseeule:")
  end

  it "lets a member insert a community emoji into a category chat draft" do
    SiteSetting.chat_enabled = true
    SiteSetting.chat_allowed_groups = Group::AUTO_GROUPS[:everyone].to_s
    channel = Fabricate(:chat_channel, chatable: child)
    channel.add(member)
    Fabricate(:chat_message, user: member, chat_channel: channel, message: "Hallo :leseeule:")
    emojis.open_manager(root)
    emojis.upload("leseeule", File.absolute_path(file_from_fixtures("logo.jpg")))
    expect(emojis).to have_entry(":leseeule:")
    PageObjects::Pages::Chat.new.visit_channel(channel)
    expect(emojis).to have_chat_image(":leseeule:")
    emojis.open_picker(chat: true)
    expect(emojis).to have_community_section(":leseeule:")
    emojis.show_section
    expect(emojis).to have_visible_option(":leseeule:")
    emojis.pick(":leseeule:")
    expect(PageObjects::Pages::ChatChannel.new.composer).to have_value(":leseeule: ")
  end

  context "in direct chats" do
    before do
      SiteSetting.chat_enabled = true
      SiteSetting.chat_allowed_groups = Group::AUTO_GROUPS[:everyone].to_s
      emojis.open_manager(root)
      emojis.upload("leseeule", File.absolute_path(file_from_fixtures("logo.jpg")))
      expect(emojis).to have_entry(":leseeule:")
    end

    it "offers shared emojis in both the editor and reaction menu and restores reactions on reload" do
      members.add(moderator)
      channel = Fabricate(:direct_message_channel, users: [member, moderator])
      message =
        Fabricate(
          :chat_message,
          user: moderator,
          chat_channel: channel,
          message: "Hallo :leseeule:",
        )
      PageObjects::Pages::Chat.new.visit_channel(channel)
      expect(emojis).to have_chat_image(":leseeule:")
      emojis.open_reactions(message)
      expect(emojis).to have_community_section(":leseeule:")
      emojis.show_section
      emojis.pick(":leseeule:")
      expect(emojis).to have_reaction(":leseeule:")
      page.refresh
      expect(emojis).to have_reaction(":leseeule:")
      emojis.remove_reaction(":leseeule:")
      expect(emojis).to have_no_reactions
      emojis.open_picker(chat: true)
      expect(emojis).to have_community_section(":leseeule:")
      emojis.show_section
      emojis.pick(":leseeule:")
      expect(PageObjects::Pages::ChatChannel.new.composer).to have_value(":leseeule: ")
    end

    it "offers the collection in mobile actions and the plus menu", mobile: true do
      members.add(moderator)
      channel = Fabricate(:direct_message_channel, users: [member, moderator])
      message =
        Fabricate(
          :chat_message,
          user: moderator,
          chat_channel: channel,
          message: "Hallo :leseeule:",
        )
      PageObjects::Pages::Chat.new.visit_channel(channel)
      expect(emojis).to have_chat_image(":leseeule:")
      emojis.open_mobile_reactions(message)
      expect(emojis).to have_community_section(":leseeule:")
      emojis.show_section
      emojis.pick(":leseeule:")
      expect(emojis).to have_reaction(":leseeule:")
      chat = PageObjects::Pages::ChatChannel.new
      chat.open_action_menu
      chat.click_action_button("emoji")
      expect(emojis).to have_community_section(":leseeule:")
      emojis.show_section
      emojis.pick(":leseeule:")
      expect(chat.composer).to have_value(":leseeule:")
    end

    it "replaces the typed partial name when opening more emojis" do
      members.add(moderator)
      channel = Fabricate(:direct_message_channel, users: [member, moderator])
      Fabricate(:chat_message, user: moderator, chat_channel: channel)
      PageObjects::Pages::Chat.new.visit_channel(channel)
      chat = PageObjects::Pages::ChatChannel.new
      chat.composer.send_keys("Hallo :gri")
      emojis.open_more
      emojis.search("eule")
      emojis.pick(":leseeule:")
      expect(chat.composer).to have_value("Hallo :leseeule: ")
    end

    it "does not offer the sender's collection when another recipient has no access" do
      channel = Fabricate(:direct_message_channel, users: [member, outsider])
      Fabricate(:chat_message, user: outsider, chat_channel: channel)
      PageObjects::Pages::Chat.new.visit_channel(channel)
      emojis.open_picker(chat: true)
      expect(emojis).to have_no_community_section
    end
  end
end
