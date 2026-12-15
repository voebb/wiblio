# frozen_string_literal: true

module ::ZlbCommunity
  # Only identifiers in this table can select a check. Never interpret a client
  # parameter as the name of a method on Permissions or Guardian.
  module PermissionRegistry
    Rule = Data.define(:key, :target_type, :needs_root, :check, :description)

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
          Rule.new("community.view", Category, false, :view?, "Open the community dashboard"),
          Rule.new("community.manage", Category, false, :manage?, "Open community management"),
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
