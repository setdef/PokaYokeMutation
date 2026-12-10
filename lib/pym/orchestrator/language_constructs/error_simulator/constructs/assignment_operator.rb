# frozen_string_literal: true

require_relative "../assignment_write"
require_relative "../edit"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module AssignmentOperator
            SWAPS = {
              # SPDX-SnippetBegin
              # SPDX-License-Identifier: Apache-2.0
              # SPDX-SnippetCopyrightText: Stryker Mutator contributors
              # SPDX-SnippetComment: Ported from assignmentOperatorReplacements in
              # packages/instrumenter/src/mutators/assignment-operator-mutator.ts of StrykerJS.
              # The port has the same pairs, leaving out `??=`, which Ruby has no operator for.
              "+=": "-=",
              "-=": "+=",
              "*=": "/=",
              "/=": "*=",
              "%=": "*=",
              "<<=": ">>=",
              ">>=": "<<=",
              "&=": "|=",
              "|=": "&=",
              "||=": "&&=",
              "&&=": "||=",
              # SPDX-SnippetEnd
            }.freeze
            private_constant(:SWAPS)

            def self.name
              "AssignmentOperator"
            end

            def self.edits(node, _ancestors)
              write = AssignmentWrite.of(node)
              swap = SWAPS[write.operator.to_sym] if write
              return [] unless write && swap && !write.string_value?

              [Edit.over(node.location, write.with_operator(swap))]
            end
          end
        end
      end
    end
  end
end
