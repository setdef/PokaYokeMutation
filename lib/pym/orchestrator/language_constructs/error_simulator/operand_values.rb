# frozen_string_literal: true

require "prism"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module OperandValues
          VALUES = { Prism::OrNode => %w[false], Prism::AndNode => %w[true] }.freeze
          private_constant(:VALUES)

          def self.of(place)
            # true || y is true, an edit that the whole condition already gets,
            # and false && y is false, the other one.
            VALUES[place.parent.class]
          end
        end
      end
    end
  end
end
