# frozen_string_literal: true

require "prism"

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
        end
      end
    end
  end
end
