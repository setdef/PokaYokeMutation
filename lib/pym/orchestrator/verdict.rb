# frozen_string_literal: true

require_relative "isolation/process_ending"
require_relative "verdict/outcome"

module PokaYokeMutation
  module Orchestrator
    class Verdict
      def initialize(run, messages, ending)
        @run = run
        @messages = messages
        @ending = ending
      end

      def result
        found = past_hit_limit || rejected || timed_out || falsely_accepted || Outcome.runtime_error(process_ending)
        found.result(@run.red_rabbit, details)
      end

      private def past_hit_limit
        # The error that ends a red rabbit test at its hit limit can fail a poka-yoke, so the hit
        # limit comes before a failure, as StrykerJS checks it before the tests' failures.
        past = @messages.hit_limit
        Outcome.past_hit_limit(past) if past
      end

      private def rejected
        # A failed poka-yoke rejects the red rabbit, whatever the process did
        # after it said so: crashed, exited with an error, or ran past its time.
        failure = @messages.failure
        Outcome.rejected(failure) if failure
      end

      private def timed_out
        # A red rabbit test whose poka-yokes never started can't get Timeout,
        # because no poka-yoke ran with its red rabbit in the code.
        Outcome.timed_out(@run.timeout_ms) if @ending.timed_out && @messages.poka_yokes_started?
      end

      private def falsely_accepted
        messages = @messages
        return unless messages.ended? && @ending.clean?

        Outcome.falsely_accepted if messages.results.size == @run.poka_yoke_ids.size
      end

      private def process_ending
        Isolation::ProcessEnding.of_run(@run, @messages, @ending)
      end

      private def details
        {
          controls: @run.controls,
          poka_yokes_completed: @messages.completed,
          duration_ms: @ending.duration_ms,
          static: @run.static,
        }
      end
    end
  end
end
