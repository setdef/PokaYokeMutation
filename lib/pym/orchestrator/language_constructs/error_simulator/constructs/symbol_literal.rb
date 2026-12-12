# frozen_string_literal: true

require "prism"
require_relative "../defined_name"
require_relative "../edit"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module SymbolLiteral
            WORD = "pym_was_here"
            private_constant(:WORD)

            def self.name
              "SymbolLiteral"
            end

            def self.edits(node, ancestors)
              case node
              when Prism::SymbolNode, Prism::InterpolatedSymbolNode
                return [] if written?(node) || DefinedName.at?(node, ancestors)

                [Edit.over(node.location, spelling(node, ancestors.last))]
              else []
              end
            end

            def self.written?(node)
              node.is_a?(Prism::SymbolNode) && node.unescaped == WORD
            end
            private_class_method(:written?)

            def self.spelling(node, parent)
              if !node.opening_loc && !node.closing_loc then WORD
              elsif !node.closing.to_s.end_with?(":") then ":#{WORD}"
              else "#{WORD}:#{shorthand(node, parent)}"
              end
            end
            private_class_method(:spelling)

            def self.shorthand(node, parent)
              # A key with no value, as in { total: } or the pattern in { total: },
              # stands for a value of its own name, which the red rabbit keeps.
              return "" unless node.is_a?(Prism::SymbolNode) && parent.is_a?(Prism::AssocNode) &&
                parent.key.equal?(node) && parent.value.is_a?(Prism::ImplicitNode)

              " #{node.unescaped}"
            end
            private_class_method(:shorthand)
          end
        end
      end
    end
  end
end
