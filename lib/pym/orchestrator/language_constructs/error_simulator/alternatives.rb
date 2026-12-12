# frozen_string_literal: true

require "prism"
require_relative "edit"
require_relative "node_text"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Alternatives
          def self.dropping(node, ancestors)
            # Prism nests A | B | C to the left, so only the outermost node gets the edits,
            # and each alternative is dropped once, not once for each node above it.
            return [] unless node.is_a?(Prism::AlternationPatternNode)
            return [] if ancestors.last.is_a?(Prism::AlternationPatternNode)

            alternatives = of(node)
            alternatives.each_index.map { |index| Edit.over(node.location, without(node, alternatives, index)) }
          end

          def self.of(node)
            node.is_a?(Prism::AlternationPatternNode) ? [*of(node.left), node.right] : [node]
          end
          private_class_method(:of)

          def self.without(node, alternatives, index)
            first, last = leaving(alternatives, index)
            NodeText.replacing(node, [[node.location.copy(start_offset: first, length: last - first), ""]])
          end
          private_class_method(:without)

          def self.leaving(alternatives, index)
            # The first alternative leaves with the operator after it, any other with the
            # one before it, so the alternatives that stay keep their own spacing.
            if index.zero?
              [alternatives.first.location.start_offset, alternatives[1].location.start_offset]
            else
              [alternatives[index - 1].location.end_offset, alternatives[index].location.end_offset]
            end
          end
          private_class_method(:leaving)
        end
      end
    end
  end
end
