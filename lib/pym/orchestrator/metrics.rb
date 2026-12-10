# frozen_string_literal: true

require_relative "../shared_kernel/verification/status"
require_relative "miss_rate"
require_relative "red_rabbit_result"

module PokaYokeMutation
  module Orchestrator
    class Metrics < Data.define(
      :rejected,
      :timeout,
      :falsely_accepted,
      :no_controls,
      :runtime_errors,
      :compile_errors,
      :ignored
    )
      def self.count(statuses)
        tally = tally_of(statuses)
        new(
          rejected: tally["Rejected"],
          timeout: tally["Timeout"],
          falsely_accepted: tally["FalselyAccepted"],
          no_controls: tally["NoControls"],
          runtime_errors: tally["RuntimeError"],
          compile_errors: tally["CompileError"],
          ignored: tally["Ignored"]
        )
      end

      def total
        to_h.values.sum
      end

      def miss_rate
        # SPDX-SnippetBegin
        # SPDX-License-Identifier: Apache-2.0
        # SPDX-SnippetCopyrightText: Stryker Mutator contributors
        # SPDX-SnippetComment: Ported from mutationScore in toMetrics in
        # packages/metrics/src/calculateMetrics.ts of mutation-testing-elements. The port keeps the
        # misses beside the detected red rabbits, for the miss rate that is 100 minus the original's
        # score, and returns nil where the original returns NaN.
        rate_of(falsely_accepted + no_controls)
        # SPDX-SnippetEnd
      end

      def controlled_miss_rate
        # SPDX-SnippetBegin
        # SPDX-License-Identifier: Apache-2.0
        # SPDX-SnippetCopyrightText: Stryker Mutator contributors
        # SPDX-SnippetComment: Ported from mutationScoreBasedOnCoveredCode in toMetrics in
        # packages/metrics/src/calculateMetrics.ts of mutation-testing-elements. The port keeps the
        # misses beside the detected red rabbits, for the miss rate that is 100 minus the original's
        # score, and returns nil where the original returns NaN.
        rate_of(falsely_accepted) || miss_rate
        # SPDX-SnippetEnd
      end

      def self.tally_of(statuses)
        statuses.each { |status| SharedKernel::Verification::Status.check(status, RedRabbitResult::STATUSES, "red rabbit") }
        Hash.new(0).merge!(statuses.tally)
      end
      private_class_method(:tally_of)

      private def detected
        rejected + timeout
      end

      private def rate_of(misses)
        MissRate.new(misses:, detected:) if (misses + detected).positive?
      end

      # @dynamic rejected, timeout, falsely_accepted, no_controls, runtime_errors, compile_errors, ignored
    end
  end
end
