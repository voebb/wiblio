# frozen_string_literal: true

unless defined?(DiscourseAi::Agents::AdminAssistant)
  RSpec.describe "Wiblio without the native admin assistant" do
    fab!(:admin)

    it "does not advertise a bot recipient on unsupported versions of Discourse AI" do
      SiteSetting.zlb_community_enabled = true
      SiteSetting.wiblio_admin_assistant_enabled = true
      user = CurrentUserSerializer.new(admin, scope: admin.guardian, root: false).as_json
      expect(user).not_to have_key(:wiblio_admin_assistant_username)
    end
  end

  return
end

require_relative "../../support/admin_assistant"

RSpec.describe ZlbCommunity::AdminAssistant do
  include_context "with the Wiblio admin assistant"

  fab!(:moderator)
  fab!(:member, :user)
  fab!(:other_user, :user)

  let(:context) do
    DiscourseAi::Agents::BotContext.new(topic:, user: admin, current_agent_id: assistant.id)
  end
  let(:topic) { Fabricate(:private_message_topic, user: admin, recipient: bot_user) }
  let(:community) do
    ZlbCommunity::ProvisionCommunity.call(name: "Existing Community", user: Fabricate(:admin))
  end

  before { SiteSetting.enable_category_group_moderation = true }

  def tool_names(context: self.context)
    assistant.runtime_tools(context:).map(&:name)
  end

  def call_tool(name, parameters = {}, context: self.context)
    assistant
      .tools
      .find { |tool| tool.name == name }
      .new(parameters, context:, agent: assistant, bot_user:, llm: nil)
      .invoke
  end

  it "only exposes local navigation, tool discovery and community reads at the start of the PM" do
    expect(tool_names).to contain_exactly(
      "load_admin_tools",
      "search_discourse_navigation",
      "wiblio_list_communities",
      "wiblio_check_community_access",
      "wiblio_preview_community",
    )
    expect(assistant.system_prompt).to include("wiblio_preview_community")
  end

  it "only discovers site settings tools and requires approval for changes" do
    loaded =
      assistant.load_tool_groups(
        %w[settings appearance categories_tags moderation],
        context:,
        llm: nil,
      )

    expect(loaded[:tools]).to contain_exactly(
      "search_settings",
      "read_site_setting",
      "change_site_setting",
    )
    expect(DiscourseAi::Agents::Tools::ChangeSiteSetting).to be_mandatory_approval
  end

  it "leaves the native tool list in place when the Wiblio feature is off" do
    SiteSetting.wiblio_admin_assistant_enabled = false

    expect(tool_names).to include("load_discourse_website_page")
    expect(tool_names).not_to include("wiblio_list_communities")
  end

  it "rejects a moderator even if the tool was selected for execution" do
    context.user = moderator

    expect(tool_names).not_to include("wiblio_list_communities")
    expect(call_tool("wiblio_list_communities")).to include(status: "error")
  end

  it "rejects a missing requester instead of borrowing the bot's permissions" do
    context.user = nil

    expect(call_tool("wiblio_list_communities")).to include(status: "error")
  end

  it "rejects a different agent using a registered Wiblio tool" do
    context.current_agent_id = -1

    expect(tool_names).not_to include("wiblio_list_communities")
    expect(call_tool("wiblio_list_communities")).to include(status: "error")
  end

  it "does not read community information into a shared private message" do
    topic.topic_allowed_users.create!(user: other_user)

    expect(tool_names).not_to include("wiblio_list_communities")
    expect(call_tool("wiblio_list_communities")).to include(status: "error")
  end

  it "provides community tools in a direct chat with the administrator" do
    channel = Fabricate(:direct_message_channel, users: [admin, bot_user])
    chat =
      DiscourseAi::Agents::BotContext.new(
        user: admin,
        channel_id: channel.id,
        current_agent_id: assistant.id,
      )

    expect(tool_names(context: chat)).to include("wiblio_list_communities")
    expect(call_tool("wiblio_list_communities", context: chat)).to have_key(:communities)
  end

  it "keeps community tools out of shared chats" do
    channel = Fabricate(:direct_message_channel, users: [admin, bot_user, other_user])
    chat =
      DiscourseAi::Agents::BotContext.new(
        user: admin,
        channel_id: channel.id,
        current_agent_id: assistant.id,
      )

    expect(tool_names(context: chat)).not_to include("wiblio_list_communities")
    expect(call_tool("wiblio_list_communities", context: chat)).to include(status: "error")
  end

  it "does not advertise a bot configured only for private messages" do
    AiAgent.find(assistant.id).update!(allow_chat_direct_messages: false)

    expect(described_class.recipient_username(admin)).to be_nil
  end

  it "lists communities visible to the requesting admin" do
    category_id = community.id
    expect(call_tool("wiblio_list_communities")[:communities].pluck(:category_id)).to eq(
      [category_id],
    )

    SiteSetting.suppress_secured_categories_from_admin = true

    expect(call_tool("wiblio_list_communities")[:communities]).to be_empty
  end

  it "reports the named account's access to member and moderation sections" do
    community.community_group.add(member)
    result =
      call_tool(
        "wiblio_check_community_access",
        { category_id: community.id, username: member.username.upcase },
      )

    expect(result).to include(
      username: member.username,
      community_access: true,
      is_default_community: true,
      can_open_creation: false,
      can_create_community: false,
      can_join_lobby: false,
    )
    expect(result[:categories].pluck(:can_view)).to eq([true, true, true, true, false])
  end

  it "previews provisioning with the existing validation and creates nothing" do
    name = "  New    Community  "
    pm_context = context
    counts = -> { [Category.count, Group.count, Topic.count, Post.count] }
    expected = ZlbCommunity::ProvisionCommunity.preview(name:, user: admin)
    expect do
      expect(call_tool("wiblio_preview_community", { name: }, context: pm_context)).to eq(expected)
    end.not_to change(&counts)
  end

  it "only exposes the configured bot recipient through the current user serializer for an admin" do
    current_user = ->(user) do
      CurrentUserSerializer.new(user, scope: user.guardian, root: false).as_json
    end

    expect(current_user.call(admin)[:wiblio_admin_assistant_username]).to eq(bot_user.username)
    expect(current_user.call(moderator)[:wiblio_admin_assistant_username]).to be_nil

    SiteSetting.wiblio_admin_assistant_enabled = false

    expect(current_user.call(admin)[:wiblio_admin_assistant_username]).to be_nil
  end

  it "reports moderation for the requested post using the member's own permissions" do
    community.community_group.add(member)
    message = Fabricate(:post, topic: Fabricate(:topic, category: community))
    answer =
      call_tool(
        "wiblio_check_community_access",
        { category_id: community.id, username: member.username, post_id: message.id },
      )
    expect(answer.fetch(:can_manage)).to eq(false)
    expect(answer.fetch(:post)).to eq(
      post_id: message.id,
      can_manage_community_post: false,
      can_assign: false,
      can_read_handout: false,
      can_modify_office_post: false,
    )
  end
end
