# frozen_string_literal: true

require "prism"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module ArgumentList
          def self.of?(node, child)
            # A block argument, as in each(&:save), is written in the list, and
            # Prism keeps it as the call's block.
            node.is_a?(Prism::CallNode) &&
              (child.equal?(node.arguments) || (child.equal?(node.block) && child.is_a?(Prism::BlockArgumentNode)))
          end
        end
      end
    end
  end
end
