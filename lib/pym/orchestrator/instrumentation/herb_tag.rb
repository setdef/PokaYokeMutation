# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class HerbTag < Data.define(:type, :opening, :from, :to)
        CODE = "AST_ERB_CONTENT_NODE"
        COMMENT = "AST_ERB_COMMENT_NODE"
        LITERAL = "<%%"
        private_constant(:CODE, :COMMENT, :LITERAL)

        def self.of(node)
          type = node.type
          return unless [CODE, COMMENT].include?(type)

          range = node.content.range
          new(type:, opening: node.tag_opening.value, from: range.from, to: range.to)
        end

        def ruby
          from...to if type == CODE && !opening.start_with?(LITERAL)
        end

        def comment
          # Herb's opening of a comment tag holds its #, where a comment
          # starts.
          (from - 1)...to if type == COMMENT
        end

        # @dynamic type, opening, from, to
      end
    end
  end
end
