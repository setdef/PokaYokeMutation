# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Plan
      class TimeLimit
        def self.overhead(green_rabbit_test)
          # SPDX-SnippetBegin
          # SPDX-License-Identifier: Apache-2.0
          # SPDX-SnippetCopyrightText: Stryker Mutator contributors
          # SPDX-SnippetComment: Ported from calculateTiming in
          # packages/core/src/process/3-dry-run-executor.ts of StrykerJS. The port times the green rabbit
          # test from its first poka-yoke's start, where the original times the dry run from the test
          # runner's start.
          [green_rabbit_test.duration_ms - total(green_rabbit_test.results), 0.0].max
          # SPDX-SnippetEnd
        end

        def self.total(results)
          results.sum(0.0, &:duration_ms)
        end

        def initialize(green_rabbit_test, config)
          @factor = config.timeout_factor
          @added = config.timeout_ms + TimeLimit.overhead(green_rabbit_test)
        end

        def of(results)
          # SPDX-SnippetBegin
          # SPDX-License-Identifier: Apache-2.0
          # SPDX-SnippetCopyrightText: Stryker Mutator contributors
          # SPDX-SnippetComment: Ported from createMutantRunPlan in
          # packages/core/src/mutants/mutant-test-planner.ts of StrykerJS. The port rounds the limit up to a
          # whole millisecond.
          ((@factor * TimeLimit.total(results)) + @added).ceil
          # SPDX-SnippetEnd
        end
      end
    end
  end
end
