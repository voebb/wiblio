# frozen_string_literal: true

RSpec.shared_context "with the Wiblio admin assistant" do
  fab!(:admin) { Fabricate(:admin, refresh_auto_groups: true) }
  fab!(:model, :fake_model)
  fab!(:bot_user) do
    Fabricate(:user, id: BotUser.new(DiscourseAi::PLUGIN_NAME).next_id, interactive_bot: true)
  end
  let(:assistant) { DiscourseAi::Agents::AdminAssistant.new }

  before do
    SiteSetting.zlb_community_enabled = true
    SiteSetting.wiblio_admin_assistant_enabled = true
    SiteSetting.discourse_ai_enabled = true
    SiteSetting.ai_bot_enabled = true
    SiteSetting.chat_enabled = true
    SiteSetting.chat_allowed_groups = Group::AUTO_GROUPS[:everyone].to_s
    AiAgent
      .find_or_initialize_by(id: assistant.id) do |agent|
        agent.assign_attributes(
          name: "Admin Assistant",
          description: "Admin assistant",
          system_prompt: "Help administrators",
        )
      end
      .update!(
        system: true,
        enabled: true,
        user: bot_user,
        allowed_group_ids: [Group::AUTO_GROUPS[:admins]],
        allow_personal_messages: true,
        allow_chat_direct_messages: true,
        require_approval: true,
        default_llm: model,
        force_default_llm: true,
      )
    SiteSetting.ai_bot_allowed_groups = Group::AUTO_GROUPS[:admins].to_s
  end
end
