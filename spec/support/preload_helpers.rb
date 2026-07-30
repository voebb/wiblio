# frozen_string_literal: true

module ZlbCommunity
  module PreloadHelpers
    def preloaded_json
      if Discourse.has_needed_version?(Discourse::VERSION::STRING, "2026.7.0")
        expect(response.body).to have_tag("script#data-preloaded")
        node = Nokogiri::HTML5.fragment(response.body).css("script#data-preloaded").first
        JSON.parse(node.text)
      else
        expect(response.body).to have_tag("div#data-preloaded")
        node = Nokogiri::HTML5.fragment(response.body).css("div#data-preloaded").first
        JSON.parse(node["data-preloaded"])
      end
    end
  end
end
