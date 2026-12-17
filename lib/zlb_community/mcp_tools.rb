# frozen_string_literal: true

require "discourse_mcp/tool_helpers"

module ::ZlbCommunity
  module McpTools
    READ_SCOPE = "mcp:wiblio:read"
    WRITE_SCOPE = "mcp:wiblio:write"
    ASSIGNMENTS_WRITE_SCOPE = "mcp:wiblio:assignments:write"
    MEMBERS_WRITE_SCOPE = "mcp:wiblio:members:write"
    MODERATION_WRITE_SCOPE = "mcp:wiblio:moderation:write"
    AUDIT_READ_SCOPE = "mcp:wiblio:audit:read"
    Schema =
      if defined?(DiscourseMcp::SchemaDefinition)
        DiscourseMcp::SchemaDefinition
      else
        require_relative "mcp_schema_compatibility"
        McpSchemaCompatibility
      end

    ID = Schema.integer(minimum: 1).freeze
    CATEGORY = { category_id: ID, name: Schema::STRING, slug: Schema::STRING }.freeze
    COMMUNITY = CATEGORY.merge(dashboard_path: Schema::STRING).freeze
    PERMISSIONS =
      CATEGORY.merge(
        can_view: Schema::BOOLEAN,
        can_reply: Schema::BOOLEAN,
        can_create_topic: Schema::BOOLEAN,
        can_moderate: Schema::BOOLEAN,
        can_review: Schema::BOOLEAN,
        assigned_reviewer: Schema::BOOLEAN,
        can_edit: Schema::BOOLEAN,
      ).freeze
    PLAN_SECTION =
      Schema.object(
        name: Schema::STRING,
        read_restricted: Schema::BOOLEAN,
        moderation_only: Schema::BOOLEAN,
        starter_topic_title: Schema::STRING,
      ).freeze
    ASSIGNEE = {
      assignee_type: Schema.string(enum: %w[user group]),
      assignee_label: Schema.string(min_length: 1, max_length: 100),
    }.freeze
    OPTIONAL_ASSIGNEE = { anyOf: [Schema.object(**ASSIGNEE), { type: "null" }] }.freeze
    ASSIGNED_TOPIC =
      Schema.object(
        topic_id: ID,
        category_id: ID,
        title: Schema::STRING,
        url: Schema::STRING,
        assignments:
          Schema.array(
            items:
              Schema.object(
                **ASSIGNEE,
                post_number: Schema.integer(nullable: true, minimum: 1),
                status: Schema::STRING_OR_NULL,
              ),
          ),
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
          "Checks community management, group ownership, membership operations, category editing and general moderation separately. can_open_creation is the account grant. can_create_community also requires category moderation. Name validation and write scope still apply. is_default_community and can_join_lobby refer only to this community. Logo use, QR management and issuing invitations are separate. With post_id, can_read_handout checks an existing protected file and can_modify_office_post checks the Office post policy, not external share access. can_review includes staff access even if no cases are pending. assigned_reviewer is a local responsibility shown in the sidebar. With post_id, can_assign describes this post only. Member operations describe the account at this community. A particular change still requires an eligible target, scope and confirmation. Supply post_id for local moderation of one visible post. Omit username to check yourself. Site administrators can also check another account.",
        input:
          Schema.object(
            required: ["category_id"],
            category_id: ID,
            post_id: ID,
            username: Schema.string(min_length: 1, max_length: 60),
          ),
        output:
          Schema.object(
            category_id: ID,
            username: Schema::STRING,
            community_access: Schema::BOOLEAN,
            can_open_creation: Schema::BOOLEAN,
            can_create_community: Schema::BOOLEAN,
            is_default_community: Schema::BOOLEAN,
            can_join_lobby: Schema::BOOLEAN,
            can_use_logo: Schema::BOOLEAN,
            can_generate_qr: Schema::BOOLEAN,
            can_create_qr_invitation: Schema::BOOLEAN,
            can_manage: Schema::BOOLEAN,
            is_group_owner: Schema::BOOLEAN,
            member_operations:
              Schema.array(items: Schema.string(enum: PermissionRegistry::MEMBER_OPERATIONS)),
            optional: ["post"],
            post:
              Schema.object(
                post_id: ID,
                can_manage_community_post: Schema::BOOLEAN,
                can_read_handout: Schema::BOOLEAN,
                can_modify_office_post: Schema::BOOLEAN,
                can_assign: Schema::BOOLEAN,
              ),
            categories: Schema.array(items: Schema.object(**PERMISSIONS)),
          ),
      ) do |args, context|
        CommunityDirectory.access(
          guardian: context.guardian,
          category_id: args.fetch("category_id"),
          username: args["username"],
          post_id: args["post_id"],
        )
      end

      register_tool(
        plugin,
        "wiblio_list_community_assignments",
        title: "List active Wiblio community assignments",
        description:
          "Lists visible, active topic and post assignments in a community and its immediate subcategories. Returns the assignee, status and topic link. Start with a community category ID from wiblio_list_communities.",
        input:
          Schema.object(
            required: ["category_id"],
            category_id: ID,
            limit: Schema.integer(minimum: 1, maximum: 100),
            after_topic_id: Schema.integer(minimum: 0),
          ),
        output:
          Schema.object(
            category_id: ID,
            topics: Schema.array(items: ASSIGNED_TOPIC),
            next_after_topic_id: Schema.integer(nullable: true),
          ),
        availability: -> { CommunityAssignments.available? },
      ) do |args, context|
        CommunityAssignments.list(
          guardian: context.guardian,
          category_id: args.fetch("category_id"),
          limit: args.fetch("limit", 25),
          after_topic_id: args.fetch("after_topic_id", 0),
        )
      end

      register_tool(
        plugin,
        "wiblio_set_community_assignment",
        title: "Change a Wiblio community assignment",
        description:
          "Assigns or unassigns one visible topic or post. Use the current assignee reported by wiblio_list_community_assignments as expected_assignee, or null if unassigned. Set assignee to null to remove the assignment and its note. Omit post_number for a topic assignment. Requires Assign permission and explicit confirmation from the user. Normal Discourse Assign notifications may apply.",
        input:
          Schema.object(
            optional: ["post_number"],
            category_id: ID,
            topic_id: ID,
            post_number: ID,
            expected_assignee: OPTIONAL_ASSIGNEE,
            assignee: OPTIONAL_ASSIGNEE,
            confirm_change: {
              type: "boolean",
              const: true,
            },
          ),
        output:
          Schema.object(
            category_id: ID,
            topic_id: ID,
            post_number: Schema.integer(nullable: true, minimum: 1),
            changed: Schema::BOOLEAN,
            assignee: OPTIONAL_ASSIGNEE,
            status: Schema::STRING_OR_NULL,
          ),
        scope: ASSIGNMENTS_WRITE_SCOPE,
        destructive: true,
        availability: -> { CommunityAssignments.available? },
      ) do |args, context|
        ChangeCommunityAssignment.new(context.guardian).call(
          category_id: args.fetch("category_id"),
          topic_id: args.fetch("topic_id"),
          post_number: args["post_number"],
          expected_assignee: args.fetch("expected_assignee")&.symbolize_keys,
          assignee: args.fetch("assignee")&.symbolize_keys,
        )
      end

      register_membership_tool(plugin)
      register_moderation_tools(plugin)
      register_audit_tool(plugin)
      register_settings_tool(plugin)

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
        scope: WRITE_SCOPE,
      ) do |args, context|
        category = ProvisionCommunity.call(name: args.fetch("name"), user: context.user)
        {
          category_id: category.id,
          name: category.name,
          dashboard_path: "/zlb-community/c/#{category.id}/dashboard",
        }
      end
    end

    def self.register_settings_tool(plugin)
      unless defined?(DiscourseMcp::Scopes::SITE_SETTINGS_READ) &&
               defined?(DiscourseMcp::Tools::SiteSettingSupport)
        return
      end

      register_tool(
        plugin,
        "wiblio_find_site_settings",
        title: "Find Discourse settings by description or name",
        description:
          "Searches visible Discourse settings by technical name, localized description, area and plugin. An exact setting name comes first. Results include native current and default values, setting type and editability. Use the exact setting name and current value with discourse_update_site_setting after the administrator confirms the change.",
        input:
          Schema.object(
            required: ["query"],
            query: Schema.string(min_length: 1, max_length: 200),
            plugin: Schema.string(min_length: 1, max_length: 200),
            locale: Schema.string(min_length: 1, max_length: 20),
            offset: Schema.integer(minimum: 0),
            limit: Schema.integer(minimum: 1, maximum: 50),
          ),
        output:
          Schema.object(
            site_settings: Schema.array(items: Schema::OBJECT),
            meta:
              Schema.object(
                locale: Schema::STRING,
                offset: Schema.integer(minimum: 0),
                limit: ID,
                returned: Schema.integer(minimum: 0),
                total: Schema.integer(minimum: 0),
                next_offset: Schema.integer(nullable: true, minimum: 1),
              ),
          ),
        scope: DiscourseMcp::Scopes::SITE_SETTINGS_READ,
        risk: :administration,
      ) do |args, context|
        SiteSettingSearch.call(guardian: context.guardian, **args.symbolize_keys)
      rescue SiteSettingSearch::InvalidLocale
        raise DiscourseMcp::ToolError, I18n.t("zlb_community.mcp.settings_locale_invalid")
      end
    end
    private_class_method :register_settings_tool

    def self.register_audit_tool(plugin)
      date = Schema.string(format: "date")
      register_tool(
        plugin,
        "wiblio_list_mcp_activity",
        title: "List MCP activity for website administrators",
        description:
          "Lists recorded MCP tool calls and rate limits across this site. Website administrators can filter by outcome, dates, username, client name, or tool name. The default range is seven calendar days ending on end_date or today. Returns counts and latency on the first page. Send next_cursor as cursor, the returned start_date and end_date, and the same filters to read the next page.",
        input:
          Schema.object(
            required: [],
            limit: Schema.integer(minimum: 1, maximum: 100),
            cursor: ID,
            filter: Schema.string(max_length: 200),
            outcome: Schema.string(enum: %w[success error rate_limited]),
            start_date: date,
            end_date: date,
          ),
        output:
          Schema.object(
            optional: ["metrics"],
            start_date: date,
            end_date: date,
            next_cursor: Schema.integer(nullable: true, minimum: 1),
            activity:
              Schema.array(
                items:
                  Schema.object(
                    id: ID,
                    occurred_at: Schema.string(format: "date-time"),
                    username: Schema::STRING_OR_NULL,
                    client_name: Schema::STRING_OR_NULL,
                    method: Schema::STRING_OR_NULL,
                    tool: Schema::STRING_OR_NULL,
                    outcome: Schema::STRING,
                    http_status: Schema::INTEGER_OR_NULL,
                    duration_ms: Schema::INTEGER_OR_NULL,
                    occurrences: ID,
                  ),
              ),
            metrics:
              Schema.object(
                tool_calls: Schema.integer(minimum: 0),
                failed_tool_calls: Schema.integer(minimum: 0),
                rate_limits: Schema.integer(minimum: 0),
                p95_latency_ms: Schema.integer(nullable: true, minimum: 0),
              ),
          ),
        scope: AUDIT_READ_SCOPE,
        risk: :administration,
        availability: -> { McpActivity.available? },
      ) { |args, context| McpActivity.list(guardian: context.guardian, **args.symbolize_keys) }
    end
    private_class_method :register_audit_tool

    def self.register_moderation_tools(plugin)
      reviewable = {
        reviewable_id: ID,
        category_id: ID,
        topic_id: Schema.integer(nullable: true, minimum: 1),
        type: Schema::STRING,
        status: Schema::STRING,
        version: Schema.integer(minimum: 0),
        review_path: Schema::STRING,
      }
      claim =
        Schema.object(user_id: ID, automatic: Schema::BOOLEAN, mine: Schema::BOOLEAN).merge(
          type: %w[object null],
        )
      action_id = Schema.string(enum: CommunityReviewQueue::SUPPORTED_ACTIONS.values)
      register_tool(
        plugin,
        "wiblio_list_community_reviewables",
        title: "List open Wiblio community review items",
        description:
          "Lists pending flagged or queued posts in a community and its immediate subcategories that you moderate. Returns the total pending_count across all pages, current version, topic claim and available actions. Open the review link or use discourse_get_reviewable to read the case before deciding.",
        input:
          Schema.object(
            optional: %w[limit offset],
            category_id: ID,
            limit: Schema.integer(minimum: 1, maximum: 50),
            offset: Schema.integer(minimum: 0),
          ),
        output:
          Schema.object(
            category_id: ID,
            pending_count: Schema.integer(minimum: 0),
            claiming: Schema.string(enum: %w[disabled optional required]),
            reviewables:
              Schema.array(
                items:
                  Schema.object(**reviewable, action_ids: Schema.array(items: action_id), claim:),
              ),
            next_offset: Schema.integer(nullable: true, minimum: 0),
          ),
        scope: DiscourseMcp::Scopes::MODERATION_READ,
      ) do |args, context|
        CommunityReviewQueue.new(context.guardian, args.fetch("category_id")).list(
          limit: args.fetch("limit", 25),
          offset: args.fetch("offset", 0),
        )
      end

      register_tool(
        plugin,
        "wiblio_resolve_community_reviewable",
        title: "Resolve an open Wiblio community review item",
        description:
          "Approves a queued post or ignores a flag without changing the flagged post. Select an action and version from the current queue, read the case, and request explicit confirmation from the user before performing it. Discourse rechecks the reviewer permissions and any claim on the topic.",
        input:
          Schema.object(
            category_id: ID,
            reviewable_id: ID,
            action_id: action_id,
            expected_version: Schema.integer(minimum: 0),
            confirm_change: {
              type: "boolean",
              const: true,
            },
          ),
        output: Schema.object(**reviewable),
        scope: MODERATION_WRITE_SCOPE,
        destructive: true,
        open_world: true,
      ) do |args, context|
        CommunityReviewQueue
          .new(context.guardian, args.fetch("category_id"))
          .with_reviewable(
            args.fetch("reviewable_id"),
            args.fetch("action_id"),
            expected_version: args.fetch("expected_version"),
          ) do |reviewable_record|
            DiscourseMcp::Tools::PerformReviewableAction.call(
              arguments: {
                "reviewable_id" => reviewable_record.id,
                "action_id" => args.fetch("action_id"),
                "expected_version" => args.fetch("expected_version"),
                "confirm" => true,
              },
              request_context: context,
            )
          end
      end

      register_tool(
        plugin,
        "wiblio_set_community_review_claim",
        title: "Claim or release a Wiblio community review topic",
        description:
          "Takes a manual claim on the topic of an open Community review item, or releases your own manual claim. A claim applies to every case on that topic. Requires explicit confirmation and follows the Discourse review claiming setting.",
        input:
          Schema.object(
            category_id: ID,
            reviewable_id: ID,
            claimed: Schema::BOOLEAN,
            confirm_change: {
              type: "boolean",
              const: true,
            },
          ),
        output:
          Schema.object(
            category_id: ID,
            reviewable_id: ID,
            topic_id: ID,
            changed: Schema::BOOLEAN,
            claim: claim,
          ),
        scope: MODERATION_WRITE_SCOPE,
      ) do |args, context|
        CommunityReviewQueue.new(context.guardian, args.fetch("category_id")).set_claim(
          reviewable_id: args.fetch("reviewable_id"),
          claimed: args.fetch("claimed"),
        )
      end
    end
    private_class_method :register_moderation_tools

    def self.register_membership_tool(plugin)
      username = Schema.string(min_length: 1, max_length: 60)
      register_tool(
        plugin,
        "wiblio_set_community_membership",
        title: "Change membership in a Wiblio community",
        description:
          "Adds or removes one existing account in the member group linked to the community. Use member true to add or false to remove. Requires group-edit rights and explicit confirmation from the user. Protects group owners and groups used for category moderation.",
        input:
          Schema.object(
            category_id: ID,
            username: username,
            member: Schema::BOOLEAN,
            confirm_change: {
              type: "boolean",
              const: true,
            },
          ),
        output:
          Schema.object(
            category_id: ID,
            group_id: ID,
            username: username,
            member: Schema::BOOLEAN,
            changed: Schema::BOOLEAN,
          ),
        scope: MEMBERS_WRITE_SCOPE,
        destructive: true,
      ) do |args, context|
        ChangeCommunityMembership.new(context.guardian).call(
          category_id: args.fetch("category_id"),
          username: args.fetch("username"),
          member: args.fetch("member"),
        )
      end
    end
    private_class_method :register_membership_tool

    def self.register_tool(
      plugin,
      identifier,
      title:,
      description:,
      input:,
      output:,
      scope: READ_SCOPE,
      risk: nil,
      destructive: false,
      open_world: false,
      availability: nil,
      &operation
    )
      write = scope.end_with?(":write")
      plugin.register_mcp_tool(
        identifier,
        title: title,
        description: description,
        implementation: ->(arguments:, request_context:) do
          tool_result { operation.call(arguments, request_context) }
        end,
        input_schema: input,
        output_schema: output,
        required_scopes: [scope],
        annotations: {
          readOnlyHint: !write,
          destructiveHint: destructive,
          openWorldHint: open_world,
        },
        risk: risk || (write ? :administration : :read),
        availability: availability,
      )
    end
    private_class_method :register_tool

    def self.tool_result
      DiscourseMcp::ToolHelpers.text_and_structured(yield)
    rescue Discourse::NotFound
      raise DiscourseMcp::ToolError, I18n.t("zlb_community.mcp.not_found")
    rescue McpActivity::InvalidDateRange
      raise DiscourseMcp::ToolError, I18n.t("zlb_community.mcp.audit_dates_invalid")
    rescue CommunityReviewQueue::TargetUnavailable
      raise DiscourseMcp::ToolError, I18n.t("mcp.errors.reviewable_not_found")
    rescue CommunityReviewQueue::ActionUnavailable
      raise DiscourseMcp::ToolError, I18n.t("mcp.errors.reviewable_action_unavailable")
    rescue CommunityReviewQueue::ClaimUnavailable
      raise DiscourseMcp::ToolError, I18n.t("zlb_community.mcp.claim_unavailable")
    rescue CommunityReviewQueue::Conflict
      raise DiscourseMcp::ToolError, I18n.t("mcp.errors.reviewable_conflict")
    rescue ChangeCommunityAssignment::Failure, ChangeCommunityMembership::Failure => error
      raise DiscourseMcp::ToolError, error.message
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
