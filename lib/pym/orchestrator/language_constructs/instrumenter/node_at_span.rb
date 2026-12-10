# frozen_string_literal: true

require "prism"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module NodeAtSpan
          CONTAINERS = [Prism::ProgramNode].freeze
          private_constant(:CONTAINERS)

          def self.find(tree, span)
            tree.breadth_first_search { |node| !CONTAINERS.include?(node.class) && span.same?(node.location) }
          end
        end
      end
    end
  end
end
