# frozen_string_literal: true

module ::ZlbCommunity
  # Only identifiers in this table can select a check. Never interpret a client
  # parameter as the name of a method on Permissions or Guardian.
  module PermissionRegistry
    Rule = Data.define(:key, :target_type, :needs_root, :check, :description)

    # Only the management dialog may submit the first set of names. The MCP
    # mutation accepts a boolean and has a separate authorization scope.
    WEB_MEMBER_OPERATIONS = %w[invite remove ban unblock block_all unblock_all].freeze
    DIRECT_MEMBER_OPERATIONS = { true => "add_direct", false => "remove_direct" }.freeze
    MEMBER_OPERATIONS = (WEB_MEMBER_OPERATIONS + DIRECT_MEMBER_OPERATIONS.values).freeze

    def self.build(rules)
      rules
        .each_with_object({}) do |rule, index|
          raise ArgumentError, "Duplicate Wiblio permission: #{rule.key}" if index.key?(rule.key)
          index[rule.key] = rule
        end
        .freeze
    end

    RULES =
      build(
        [
          Rule.new(
            "community.create",
            User,
            false,
            :create_community?,
            "Open the community creation form",
          ),
          Rule.new(
            "community.default",
            User,
            false,
            :entry_category,
            "Enter a community from the forum home page",
          ),
          Rule.new("community.view", Category, false, :view?, "Open the community dashboard"),
          Rule.new(
            "lobby.join",
            Category,
            false,
            :permanent_lobby,
            "Join the permanent community lobby",
          ),
          Rule.new("logo.use", Category, false, :use_logo?, "Use the community logo workshop"),
          Rule.new(
            "logo.generate_qr",
            Category,
            false,
            :generate_qr?,
            "Manage the community invitation QR code",
          ),
          Rule.new(
            "logo.create_invitation",
            Category,
            false,
            :create_qr_invitation?,
            "Issue an invitation for the linked group",
          ),
          Rule.new(
            "handout.read",
            Post,
            true,
            :read_handout?,
            "Read the protected handout on its original post",
          ),
          Rule.new(
            "office.modify_post",
            Post,
            true,
            :modify_office_post?,
            "Use Office actions on this post",
          ),
          Rule.new("community.manage", Category, false, :manage?, "Open community management"),
          Rule.new("members.invite", Category, false, :manage_members?, "Send an invitation"),
          Rule.new(
            "members.remove",
            Category,
            false,
            :manage_members?,
            "Remove a community member",
          ),
          Rule.new(
            "members.ban",
            Category,
            false,
            :manage_members?,
            "Remove and prevent rejoining",
          ),
          Rule.new("members.unblock", Category, false, :member_manager?, "Lift the local block"),
          Rule.new(
            "members.block_all",
            Category,
            false,
            :manage_global_blocks?,
            "Block future joins across communities",
          ),
          Rule.new(
            "members.unblock_all",
            Category,
            false,
            :manage_global_blocks?,
            "Lift a global block",
          ),
          Rule.new(
            "members.read_all_blocks",
            Category,
            false,
            :manage_global_blocks?,
            "Read blocks across communities",
          ),
          Rule.new(
            "members.add_direct",
            Category,
            false,
            :edit_member_group?,
            "Add a regular group member directly",
          ),
          Rule.new(
            "members.remove_direct",
            Category,
            false,
            :edit_member_group?,
            "Remove a regular group member directly",
          ),
          Rule.new(
            "members.read_directory",
            Group,
            false,
            :directory_grant?,
            "Supplement Discourse group directory access",
          ),
          Rule.new(
            "review.sidebar",
            Category,
            true,
            :assigned_reviewer?,
            "Show an assigned category in the community sidebar",
          ),
          Rule.new(
            "review.queue",
            Category,
            true,
            :review_queue?,
            "Review this category even when its queue is empty",
          ),
          Rule.new("review.claim", Topic, true, :claim_topic?, "Claim or release a review topic"),
          Rule.new(
            "review.decide",
            Reviewable,
            true,
            :review_case?,
            "Review a pending post or flag",
          ),
          Rule.new(
            "assignments.list",
            Category,
            false,
            :list_assignments?,
            "List visible assignments",
          ),
          Rule.new(
            "assignments.change_topic",
            Topic,
            true,
            :assign_topic?,
            "Change a topic assignment",
          ),
          Rule.new(
            "assignments.change_post",
            Post,
            true,
            :assign_post?,
            "Change a post assignment",
          ),
          Rule.new("category.edit", Category, true, :edit?, "Edit this category in its community"),
          Rule.new(
            "post.moderate_local",
            Post,
            false,
            :moderation_root,
            "Open local post moderation",
          ),
        ],
      )
  end
end
