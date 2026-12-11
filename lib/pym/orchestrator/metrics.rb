# frozen_string_literal: true

require_relative "../shared_kernel/verification/status"
require_relative "minimum_miss_rate"
require_relative "miss_rate"
require_relative "pending"
require_relative "red_rabbit_result"

module PokaYokeMutation
  module Orchestrator
    class Metrics < Data.define(:counts)
      STATUSES = [*RedRabbitResult::STATUSES, Pending::STATUS].freeze
      private_constant(:STATUSES)

      def self.count(statuses)
        statuses.each { |status| SharedKernel::Verification::Status.check(status, STATUSES, "red rabbit") }
        new(counts: statuses.tally)
      end

      def of(status)
        counts.fetch(status, 0)
      end

      def miss_rate
        # SPDX-SnippetBegin
        # SPDX-License-Identifier: Apache-2.0
        # SPDX-SnippetCopyrightText: Stryker Mutator contributors
        # SPDX-SnippetComment: Ported from mutationScore in toMetrics in
        # packages/metrics/src/calculateMetrics.ts of mutation-testing-elements. The port keeps the
        # misses beside the detected red rabbits, for the miss rate that is 100 minus the original's
        # score, and returns nil where the original returns NaN.
        rate_of(of("FalselyAccepted") + of("NoControls"))
        # SPDX-SnippetEnd
      end

      def minimum_miss_rate
        no_controls = of("NoControls")
        pending = of(Pending::STATUS)
        MinimumMissRate.new(no_controls:, pending:) if (no_controls + pending).positive?
      end

      def controlled_miss_rate
        # SPDX-SnippetBegin
        # SPDX-License-Identifier: Apache-2.0
        # SPDX-SnippetCopyrightText: Stryker Mutator contributors
        # SPDX-SnippetComment: Ported from mutationScoreBasedOnCoveredCode in toMetrics in
        # packages/metrics/src/calculateMetrics.ts of mutation-testing-elements. The port keeps the
        # misses beside the detected red rabbits, for the miss rate that is 100 minus the original's
        # score, and returns nil where the original returns NaN.
        rate_of(of("FalselyAccepted")) || miss_rate
        # SPDX-SnippetEnd
      end

      private def detected
        of("Rejected") + of("Timeout")
      end

      private def rate_of(misses)
        MissRate.new(misses:, detected:) if (misses + detected).positive?
      end

      # @dynamic counts
    end
  end
end
