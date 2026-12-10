# frozen_string_literal: true

require_relative "../operation"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module ArithmeticOperator
            PAIRS = {
              # SPDX-SnippetBegin
              # SPDX-License-Identifier: Apache-2.0
              # SPDX-SnippetCopyrightText: Stryker Mutator contributors
              # SPDX-SnippetComment: Ported from arithmeticOperatorReplacements in
              # packages/instrumenter/src/mutators/arithmetic-operator-mutator.ts of StrykerJS.
              # The port has the same pairs.
              "+": %w[-],
              "-": %w[+],
              "*": %w[/],
              "/": %w[*],
              "%": %w[*],
              # SPDX-SnippetEnd
            }.freeze
            private_constant(:PAIRS)

            def self.name
              "ArithmeticOperator"
            end

            def self.edits(node, _ancestors)
              Operation.edits(node, PAIRS, &:string_operand?)
            end
          end
        end
      end
    end
  end
end
