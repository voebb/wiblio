# frozen_string_literal: true

module ZlbCommunity
  module SiteSettingLabels
    # Admin search skips :site_setting_result. Resolve our labels before the shared,
    # locale-independent name cache, including the switch for a disabled plugin.
    def humanized_names(name)
      return super unless plugins[name.to_sym] == ZlbCommunity::PLUGIN_NAME

      I18n.t("zlb_community.setting_labels.#{name}", default: nil) || super
    end

    # The settings filter matches keys, keywords and descriptions, but not labels.
    def keywords(name)
      terms = super
      return terms unless plugins[name.to_sym] == ZlbCommunity::PLUGIN_NAME

      terms | [humanized_names(name)]
    end
  end
end
