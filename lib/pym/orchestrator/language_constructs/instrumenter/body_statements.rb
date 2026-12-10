# frozen_string_literal: true

require "prism"
require_relative "../source_code/bodies"
require_relative "unwrappable"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module BodyStatements
          def self.holds?(node, parent, grandparent)
            node.is_a?(Prism::StatementsNode) && SourceCode::Bodies.owner?(parent) && !Unwrappable.at?(
              node,
              parent,
              grandparent
            )
          end
        end
      end
    end
  end
end
