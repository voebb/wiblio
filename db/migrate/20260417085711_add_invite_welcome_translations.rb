# frozen_string_literal: true
class AddInviteWelcomeTranslations < ActiveRecord::Migration[8.0]
  def up
    TranslationOverride.find_or_create_by!(
      locale: "en",
      translation_key: "js.invites.welcome_to",
    ) { |t| t.value = "Yay, you've been invited!" }

    TranslationOverride.find_or_create_by!(
      locale: "de",
      translation_key: "js.invites.welcome_to",
    ) { |t| t.value = "Juhu, Du wurdest eingeladen!" }
  end

  def down
  end
end
