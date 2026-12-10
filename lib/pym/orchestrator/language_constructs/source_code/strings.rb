# frozen_string_literal: true

require "prism"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module SourceCode
        module Strings
          LITERALS = [
            Prism::StringNode,
            Prism::InterpolatedStringNode,
            Prism::XStringNode,
            Prism::InterpolatedXStringNode,
          ].freeze
          private_constant(:LITERALS)

          def self.literal?(node)
            LITERALS.include?(node.class)
          end

          def self.heredocs_at(node)
            case node
            when Prism::StringNode, Prism::InterpolatedStringNode, Prism::XStringNode, Prism::InterpolatedXStringNode
              node.heredoc? ? [node] : []
            else []
            end
          end
        end
      end
    end
  end
end
