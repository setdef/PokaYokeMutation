# frozen_string_literal: true

require_relative "../prefix"
require_relative "../signed_literal"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module UnaryOperator
            PREFIXES = {
              # SPDX-SnippetBegin
              # SPDX-License-Identifier: Apache-2.0
              # SPDX-SnippetCopyrightText: Stryker Mutator contributors
              # SPDX-SnippetComment: Ported from UnaryOperator in
              # packages/instrumenter/src/mutators/unary-operator-mutator.ts of StrykerJS.
              # The port has the pairs for `+` and `~`, and drops the operator of `-` where the original makes `+`.
              "-@": [nil],
              "+@": ["-"],
              "~": [nil],
              # SPDX-SnippetEnd
            }.freeze
            private_constant(:PREFIXES)

            def self.name
              "UnaryOperator"
            end

            def self.edits(node, ancestors)
              # nil in PREFIXES drops the operator, which gives the same value as +a
              # on a number and works on any receiver, where +a raises NoMethodError
              # for a class that has no +@.
              Prefix.edits(node, PREFIXES, &:string_sign?) + [SignedLiteral.of(node, ancestors.last)&.edit].compact
            end
          end
        end
      end
    end
  end
end
