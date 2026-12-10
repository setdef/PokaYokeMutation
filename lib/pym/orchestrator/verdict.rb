# frozen_string_literal: true

require_relative "isolation/process_ending"
require_relative "red_rabbit_result"

module PokaYokeMutation
  module Orchestrator
    class Verdict
      TIMED_OUT = "Your poka-yokes ran past this red rabbit's time limit of %<limit>s ms, and none of them had failed."
      private_constant(:TIMED_OUT)

      def initialize(run, messages, ending)
        @run = run
        @messages = messages
        @ending = ending
        @failure = messages.failure
      end

      def result
        status, status_reason = judged
        RedRabbitResult.new(red_rabbit: @run.red_rabbit, status:, status_reason:, **details)
      end

      private def judged
        # A failed poka-yoke rejects the red rabbit, whatever the process did
        # after it said so: crashed, exited with an error, or ran past its time.
        failure = @failure
        return ["Rejected", failure.failure_message] if failure
        return ["Timeout", format(TIMED_OUT, limit: @run.timeout_ms)] if timed_out?
        return ["FalselyAccepted", nil] if falsely_accepted?

        ["RuntimeError", Isolation::ProcessEnding.of_run(@run, @messages, @ending).to_s]
      end

      private def details
        {
          rejected_by:,
          controls: @run.controls,
          poka_yokes_completed:,
          duration_ms: @ending.duration_ms,
          static: @run.static,
        }
      end

      private def poka_yokes_completed
        @messages.results.count { |result| result.status != "skipped" }
      end

      private def rejected_by
        failure = @failure
        failure ? [failure.poka_yoke.id] : []
      end

      private def timed_out?
        # A red rabbit test whose poka-yokes never started can't get Timeout,
        # because no poka-yoke ran with its red rabbit in the code.
        @ending.timed_out && @messages.poka_yokes_started?
      end

      private def falsely_accepted?
        @messages.ended? && @ending.clean? && @messages.results.size == @run.poka_yoke_ids.size
      end
    end
  end
end
