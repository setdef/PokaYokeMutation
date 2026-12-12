# frozen_string_literal: true

require "prism"
require_relative "../edit"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module NumberLiteral
            SUFFIXES = { Prism::IntegerNode => "", Prism::FloatNode => ".0", Prism::RationalNode => "r" }.freeze
            private_constant(:SUFFIXES)

            def self.name
              "NumberLiteral"
            end

            def self.edits(node, ancestors)
              # The number inside 2i is part of the literal, and the edit of 2i covers it.
              return [] if ancestors.last.is_a?(Prism::ImaginaryNode)

              replacement = replacement(node)
              replacement ? [Edit.over(node.location, replacement)] : []
            end

            def self.replacement(node)
              case node
              when Prism::IntegerNode, Prism::FloatNode, Prism::RationalNode
                "#{node.value.zero? ? 1 : 0}#{SUFFIXES[node.class]}"
              when Prism::ImaginaryNode then "#{replacement(node.numeric)}i"
              end
            end
            private_class_method(:replacement)
          end
        end
      end
    end
  end
end
