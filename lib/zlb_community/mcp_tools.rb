# frozen_string_literal: true

require "discourse_mcp/schema_definition"
require "discourse_mcp/tool_helpers"

module ::ZlbCommunity
  module McpTools
    READ_SCOPE = "mcp:wiblio:read"
    WRITE_SCOPE = "mcp:wiblio:write"
    Schema = DiscourseMcp::SchemaDefinition

    ID = Schema.integer(minimum: 1).freeze
    CATEGORY = { category_id: ID, name: Schema::STRING, slug: Schema::STRING }.freeze
    COMMUNITY = CATEGORY.merge(dashboard_path: Schema::STRING).freeze
    PERMISSIONS =
      CATEGORY.merge(
        can_view: Schema::BOOLEAN,
        can_reply: Schema::BOOLEAN,
        can_create_topic: Schema::BOOLEAN,
        can_moderate: Schema::BOOLEAN,
      ).freeze
    PLAN_SECTION =
      Schema.object(
        name: Schema::STRING,
        read_restricted: Schema::BOOLEAN,
        moderation_only: Schema::BOOLEAN,
        starter_topic_title: Schema::STRING,
      ).freeze
    NAME = Schema.string(min_length: 1, max_length: 200).freeze

    def self.register(plugin)
      register_tool(
        plugin,
        "wiblio_list_communities",
        title: "List Wiblio communities",
        description:
          "Lists Wiblio communities accessible to the signed-in user. Start here to find a community category ID.",
        input:
          Schema.object(
            required: [],
            limit: Schema.integer(minimum: 1, maximum: 100),
            after_id: Schema.integer(minimum: 0),
          ),
        output:
          Schema.object(
            communities: Schema.array(items: Schema.object(**COMMUNITY)),
            next_after_id: Schema.integer(nullable: true),
          ),
      ) do |args, context|
        CommunityDirectory.list(
          guardian: context.guardian,
          limit: args.fetch("limit", 25),
          after_id: args.fetch("after_id", 0),
        )
      end

      register_tool(
        plugin,
        "wiblio_get_community",
        title: "Get a Wiblio community",
        description:
          "Returns a Wiblio community, its dashboard path and its immediate subcategories visible to the signed-in user.",
        input: Schema.object(category_id: ID),
        output:
          Schema.object(**COMMUNITY, subcategories: Schema.array(items: Schema.object(**CATEGORY))),
      ) do |args, context|
        CommunityDirectory.details(
          guardian: context.guardian,
          category_id: args.fetch("category_id"),
        )
      end

      register_tool(
        plugin,
        "wiblio_check_community_access",
        title: "Check Wiblio community access",
        description:
          "Checks category-level visibility, reply, topic creation and moderation rights. Omit username to check yourself. Site administrators can also check another account.",
        input:
          Schema.object(
            required: ["category_id"],
            category_id: ID,
            username: Schema.string(min_length: 1, max_length: 60),
          ),
        output:
          Schema.object(
            category_id: ID,
            username: Schema::STRING,
            community_access: Schema::BOOLEAN,
            categories: Schema.array(items: Schema.object(**PERMISSIONS)),
          ),
      ) do |args, context|
        CommunityDirectory.access(
          guardian: context.guardian,
          category_id: args.fetch("category_id"),
          username: args["username"],
        )
      end

      register_tool(
        plugin,
        "wiblio_preview_community",
        title: "Preview creating a Wiblio community",
        description:
          "Checks whether the signed-in user can provision this name and previews the private groups, sections and starter topics. This operation creates no records.",
        input: Schema.object(name: NAME),
        output:
          Schema.object(
            name: Schema::STRING,
            member_group_name: Schema::STRING,
            moderation_group_name: Schema::STRING,
            sections: Schema.array(items: PLAN_SECTION),
            ready: Schema::BOOLEAN,
          ),
      ) { |args, context| ProvisionCommunity.preview(name: args.fetch("name"), user: context.user) }

      register_tool(
        plugin,
        "wiblio_create_community",
        title: "Create a Wiblio community",
        description:
          "Creates a private Wiblio community, its starter content and scoped moderation. Preview the plan first and use confirm_change only after the user confirms the creation.",
        input: Schema.object(name: NAME, confirm_change: { type: "boolean", const: true }),
        output:
          Schema.object(category_id: ID, name: Schema::STRING, dashboard_path: Schema::STRING),
        write: true,
      ) do |args, context|
        category = ProvisionCommunity.call(name: args.fetch("name"), user: context.user)
        {
          category_id: category.id,
          name: category.name,
          dashboard_path: "/zlb-community/c/#{category.id}/dashboard",
        }
      end
    end

    def self.register_tool(
      plugin,
      identifier,
      title:,
      description:,
      input:,
      output:,
      write: false,
      &operation
    )
      plugin.register_mcp_tool(
        identifier,
        title: title,
        description: description,
        implementation: ->(arguments:, request_context:) do
          tool_result { operation.call(arguments, request_context) }
        end,
        input_schema: input,
        output_schema: output,
        required_scopes: [write ? WRITE_SCOPE : READ_SCOPE],
        annotations: {
          readOnlyHint: !write,
          destructiveHint: false,
          openWorldHint: false,
        },
        risk: write ? :administration : :read,
      )
    end
    private_class_method :register_tool

    def self.tool_result
      DiscourseMcp::ToolHelpers.text_and_structured(yield)
    rescue Discourse::NotFound
      raise DiscourseMcp::ToolError, I18n.t("zlb_community.mcp.not_found")
    rescue ProvisionCommunity::InvalidName
      raise DiscourseMcp::ToolError, I18n.t("zlb_community.provisioning.invalid_name")
    rescue ProvisionCommunity::NameTaken
      raise DiscourseMcp::ToolError, I18n.t("zlb_community.provisioning.name_taken")
    rescue ProvisionCommunity::ModerationDisabled
      raise DiscourseMcp::ToolError, I18n.t("zlb_community.provisioning.moderation_disabled")
    rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotSaved
      raise DiscourseMcp::ToolError, I18n.t("zlb_community.provisioning.creation_failed")
    end
    private_class_method :tool_result
  end
end
