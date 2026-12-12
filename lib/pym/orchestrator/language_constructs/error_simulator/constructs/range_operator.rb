# frozen_string_literal: true

require "prism"
require_relative "../edit"
require_relative "../node_text"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module RangeOperator
            def self.name
              "RangeOperator"
            end

            def self.edits(node, _ancestors)
              case node
              when Prism::RangeNode, Prism::FlipFlopNode then swapped(node)
              else []
              end
            end

            def self.swapped(node)
              # An endless range iterates, slices, and tests membership the same way
              # with either operator. A flip-flop is a FlipFlopNode, not a RangeNode, and the
              # operator decides whether it tests its end where it turned on.
              return [] unless node.right

              operator = node.exclude_end? ? ".." : "..."
              [Edit.over(node.location, NodeText.replacing(node, [[node.operator_loc, operator]]))]
            end
            private_class_method(:swapped)
          end
        end
      end
    end
  end
end
