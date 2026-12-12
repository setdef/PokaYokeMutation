# frozen_string_literal: true

require "prism"
require_relative "place"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module LoadTime
          OWNERS = [Prism::ProgramNode, Prism::ClassNode, Prism::ModuleNode, Prism::SingletonClassNode].freeze
          private_constant(:OWNERS)

          def self.owner?(node)
            OWNERS.include?(node.class)
          end

          def self.statement?(node, ancestors)
            place = Place.of(node, ancestors)
            place.parent.is_a?(Prism::StatementsNode) && owner?(place.grandparent)
          end
        end
      end
    end
  end
end
