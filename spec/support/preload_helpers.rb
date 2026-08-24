# frozen_string_literal: true

module ZlbCommunity
  module PreloadHelpers
    def preloaded_json
      expect(response.body).to have_tag("script#data-preloaded")
      node = Nokogiri::HTML5.fragment(response.body).css("script#data-preloaded").first
      JSON.parse(node.text)
    end
  end
end
