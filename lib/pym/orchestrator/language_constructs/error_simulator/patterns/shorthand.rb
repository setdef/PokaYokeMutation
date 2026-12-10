# frozen_string_literal: true

require_relative "change"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Patterns
          module Shorthand
            TOKENS = %i[digit nondigit space nonspace word nonword].freeze
            private_constant(:TOKENS)

            def self.of(expression)
              return [] unless expression.type == :type && TOKENS.include?(expression.token)

              [Change.of(expression, "Character class shorthand", expression.to_s(:base).swapcase)]
            end
          end
        end
      end
    end
  end
end
