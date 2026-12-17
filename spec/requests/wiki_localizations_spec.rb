# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe PostLocalizationsController do
  include_context "with separately moderated communities"

  fab!(:author) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:topic) { Fabricate(:topic, category: root, user: author, locale: "de") }
  fab!(:opening) { Fabricate(:post, topic:, user: author, locale: "de") }
  fab!(:wiki) { Fabricate(:post, topic:, user: author, wiki: true, locale: "de") }
  let(:translation) { "A shared reading list for our community" }

  before do
    members.add(author)
    SiteSetting.content_localization_enabled = true
    SiteSetting.content_localization_supported_locales = "de|en"
    SiteSetting.content_localization_allowed_groups = "1|2"
    SiteSetting.content_localization_allow_author_localization = true
    SiteSetting.edit_wiki_post_allowed_groups = "1|2|10"
    sign_in(member)
  end

  def translate(target)
    post "/post_localizations/create_or_update.json",
         params: {
           post_id: target.id,
           locale: "en",
           raw: translation,
         }
  end

  describe "#create_or_update" do
    it "allows a wiki editor to translate another member's reply without title rights" do
      translate(wiki)
      expect(response.status).to eq(201)
      expect(PostLocalization.find_by!(post: wiki, locale: "en")).to have_attributes(
        raw: translation,
        localizer_user_id: member.id,
      )
      expect(member.guardian.can_localize_topic?(topic)).to be(false)
    end

    it "keeps the translation of ordinary posts restricted to existing translators" do
      translate(opening)
      expect(response.status).to eq(403)
      expect(member.guardian.can_localize_content?).to be(false)
    end

    it "rejects a translation when a moderator locks the wiki" do
      wiki.update!(locked_by_id: admin.id)
      translate(wiki)
      expect(response.status).to eq(403)
    end

    it "checks current edit rights even if the translation editor was already open" do
      get "/post_localizations/#{wiki.id}.json"
      expect(response.status).to eq(200)
      SiteSetting.edit_wiki_post_allowed_groups = "1|2"
      translate(wiki)
      expect(response.status).to eq(403)
    end

    it "does not grant access to a private community" do
      sign_in(outsider)
      translate(wiki)
      expect(response.status).to eq(404)
    end

    it "keeps hidden wikis inaccessible to regular editors" do
      opening.update!(wiki: true, hidden: true)
      expect(member.guardian.can_localize_post?(opening)).to be(false)
      expect(member.guardian.can_localize_topic?(topic)).to be(false)
    end

    it "keeps the existing author and category moderator permissions" do
      mods.add(outsider)
      expect(author.guardian.can_localize_post?(opening)).to be(true)
      expect(outsider.guardian.can_localize_post?(opening)).to be(true)
      expect(outsider.guardian.can_localize_topic?(topic)).to be(true)
    end

    it "respects the plugin and localization switches for a wiki opening post" do
      opening.update!(wiki: true)
      expect(member.guardian.can_localize_topic?(topic.id)).to be(true)
      expect(member.guardian.can_localize_post?(opening.id)).to be(true)
      SiteSetting.zlb_community_enabled = false
      expect(member.guardian.can_localize_post?(opening)).to be(false)
      expect(member.guardian.can_localize_topic?(topic)).to be(false)
      SiteSetting.zlb_community_enabled = true
      SiteSetting.content_localization_enabled = false
      expect(member.guardian.can_localize_post?(opening)).to be(false)
      expect(member.guardian.can_localize_topic?(topic)).to be(false)
    end
  end
end
