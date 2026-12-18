# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Plan
      class HitLimit
        FACTOR = 100
        private_constant(:FACTOR)

        def initialize(green_rabbit_test, map)
          @counts = green_rabbit_test.hit_counts
          @map = map
        end

        def of(id)
          # A static red rabbit's test runs in a process of its own, so its time limit ends no
          # other red rabbit test.
          return if @map.static?(id)

          count = @counts.fetch(id, 0)
          # SPDX-SnippetBegin
          # SPDX-License-Identifier: Apache-2.0
          # SPDX-SnippetCopyrightText: Stryker Mutator contributors
          # SPDX-SnippetComment: Ported from HIT_LIMIT_FACTOR and createMutantRunPlan in
          # packages/core/src/mutants/mutant-test-planner.ts of StrykerJS. The port gives no limit for
          # a count of 0, as StrykerJS's test runners read a limit of 0.
          count.positive? ? count * FACTOR : nil
          # SPDX-SnippetEnd
        end
      end
    end
  end
end
