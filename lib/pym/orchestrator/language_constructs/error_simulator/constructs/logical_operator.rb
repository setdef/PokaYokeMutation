# frozen_string_literal: true

require_relative "../junction"
require_relative "../script_guard"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module LogicalOperator
            SWAPS = {
              # SPDX-SnippetBegin
              # SPDX-License-Identifier: Apache-2.0
              # SPDX-SnippetCopyrightText: Stryker Mutator contributors
              # SPDX-SnippetComment: Ported from logicalOperatorReplacements in
              # packages/instrumenter/src/mutators/logical-operator-mutator.ts of StrykerJS.
              # The port has the pairs for `&&` and `||`, leaving out `??`, which Ruby has no operator for, and
              # adding `and` and `or`.
              "&&": "||",
              "||": "&&",
              and: "or",
              or: "and",
              # SPDX-SnippetEnd
            }.freeze
            private_constant(:SWAPS)

            def self.name
              "LogicalOperator"
            end

            def self.edits(node, _ancestors)
              return [] if ScriptGuard.decided_by?(node)

              [Junction.of(node)&.edit(SWAPS)].compact
            end
          end
        end
      end
    end
  end
end
