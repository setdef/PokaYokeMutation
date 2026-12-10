# frozen_string_literal: true

require "prism"
require_relative "../edit"
require_relative "../node_text"
require_relative "heredoc"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Patterns
          module Literal
            def self.of(node, changed, description)
              whole = node.location
              case node
              when Prism::RegularExpressionNode, Prism::MatchLastLineNode
                Edit.over(whole, NodeText.replacing(node, [[node.content_loc, changed]]), description)
              else
                return Heredoc.edit(node, changed, description) if node.heredoc?

                Edit.over(whole, changed.inspect, description)
              end
            end
          end
        end
      end
    end
  end
end
