# frozen_string_literal: true

require "prism"
require_relative "../edit"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module NullLiteral
            FILLER = '"pym was here!"'
            private_constant(:FILLER)

            def self.name
              "NullLiteral"
            end

            def self.edits(node, _ancestors)
              node.is_a?(Prism::NilNode) ? [Edit.over(node.location, FILLER)] : []
            end
          end
        end
      end
    end
  end
end
