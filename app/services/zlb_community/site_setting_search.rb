# frozen_string_literal: true

module ::ZlbCommunity
  class SiteSettingSearch
    class InvalidLocale < StandardError
    end

    SITE_SETTINGS = DiscourseMcp::Tools::SiteSettingSupport
    SEARCH_FIELDS = %i[setting humanized_name description category primary_area plugin].freeze

    def self.call(guardian:, query:, plugin: nil, locale: nil, offset: 0, limit: 25)
      SITE_SETTINGS.ensure_admin!(guardian)
      locale ||= guardian.user.effective_locale
      raise InvalidLocale unless I18n.locale_available?(locale)

      I18n.with_locale(locale) do
        settings = matching_settings(normalize(query), plugin)
        page = settings.slice(offset, limit) || []
        next_offset = offset + page.size
        {
          site_settings: page.map { |setting| SITE_SETTINGS.project(setting) },
          meta: {
            locale: locale.to_s,
            offset: offset,
            limit: limit,
            returned: page.size,
            total: settings.size,
            next_offset: next_offset < settings.size ? next_offset : nil,
          },
        }
      end
    end

    def self.matching_settings(query, plugin)
      return [] if query.empty?

      terms = query.split
      SITE_SETTINGS
        .settings({ "plugin" => plugin })
        .select do |setting|
          text = normalize(setting.values_at(*SEARCH_FIELDS).join(" "))
          terms.all? { |term| text.include?(term) }
        end
        .sort_by do |setting|
          name = setting.fetch(:setting).to_s
          [normalize(name) == query ? 0 : 1, name]
        end
    end
    private_class_method :matching_settings

    def self.normalize(value)
      value.unicode_normalize.downcase.gsub(/[[:space:]_-]+/, " ").strip
    end
    private_class_method :normalize
  end
end
