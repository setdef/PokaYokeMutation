# frozen_string_literal: true

require "prism"
require_relative "../defined_name"
require_relative "../edit"
require_relative "../name_kind"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module SymbolLiteral
            def self.name
              "SymbolLiteral"
            end

            def self.edits(node, ancestors)
              case node
              when Prism::SymbolNode, Prism::InterpolatedSymbolNode
                word = NameKind.replacement(node)
                return [] if written?(node, word) || DefinedName.at?(node, ancestors)

                [Edit.over(node.location, spelling(node, word, ancestors.last))]
              else []
              end
            end

            def self.written?(node, word)
              node.is_a?(Prism::SymbolNode) && node.unescaped == word
            end
            private_class_method(:written?)

            def self.spelling(node, word, parent)
              if !node.opening_loc && !node.closing_loc then word
              elsif !node.closing.to_s.end_with?(":") then ":#{word}"
              else "#{key(word)}:#{shorthand(node, parent)}"
              end
            end
            private_class_method(:spelling)

            def self.key(word)
              word.match?(/\A[@$]/) ? %("#{word}") : word
            end
            private_class_method(:key)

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
