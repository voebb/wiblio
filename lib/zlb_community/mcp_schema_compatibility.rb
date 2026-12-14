# frozen_string_literal: true

require "discourse_mcp/output_schema"

module ::ZlbCommunity
  # Discourse 2026.11 exposes the schema types through OutputSchema.
  module McpSchemaCompatibility
    include DiscourseMcp::OutputSchema

    module_function

    def string(min_length: nil, max_length: nil, format: nil, **keywords)
      STRING.merge({ minLength: min_length, maxLength: max_length, format: }.compact, keywords)
    end

    def integer(minimum: nil, maximum: nil, nullable: false)
      type = nullable ? INTEGER_OR_NULL : INTEGER
      type.merge({ minimum:, maximum: }.compact)
    end

    def array(items:)
      ARRAY.merge(items:)
    end

    def object(optional: [], required: nil, **properties)
      schema = DiscourseMcp::OutputSchema.object(optional:, **properties)
      required ? schema.merge(required:) : schema
    end
  end
end
