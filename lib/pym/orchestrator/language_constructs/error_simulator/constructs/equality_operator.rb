# frozen_string_literal: true

require_relative "../comparison"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module EqualityOperator
            PAIRS = {
              # SPDX-SnippetBegin
              # SPDX-License-Identifier: Apache-2.0
              # SPDX-SnippetCopyrightText: Stryker Mutator contributors
              # SPDX-SnippetComment: Ported from operators in
              # packages/instrumenter/src/mutators/equality-operator-mutator.ts of StrykerJS.
              # The port has the same pairs, leaving out `===` and `!==`, which Ruby has no counterpart for.
              "<": %w[<= >=],
              "<=": %w[< >],
              ">": %w[>= <=],
              ">=": %w[> <],
              "==": %w[!=],
              "!=": %w[==],
              # SPDX-SnippetEnd
            }.freeze
            private_constant(:PAIRS)

            def self.name
              "EqualityOperator"
            end

            def self.edits(node, _ancestors)
              Comparison.edits(node, PAIRS, &:script_check?) + [Comparison.of(node, %i[<=>])&.swapped].compact
            end
          end
        end
      end
    end
  end
end
