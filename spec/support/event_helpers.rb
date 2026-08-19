# frozen_string_literal: true

module ZlbCommunity
  module EventHelpers
    def enable_events_plugin(value)
      setting =
        (
          if SiteSetting.respond_to?(:discourse_events_enabled)
            :discourse_events_enabled
          else
            :calendar_enabled
          end
        )
      SiteSetting.public_send(:"#{setting}=", value)
    end
  end
end
