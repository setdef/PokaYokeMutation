# frozen_string_literal: true

require_relative "process_ending"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class GreenRabbitTestReason < Data.define(:green_rabbit_test, :messages, :ending, :lost_status)
        FAILED = "False alarm in the green rabbit test: the poka-yoke %<poka_yoke>s rejected your unchanged code, " \
          "so it can't show whether it rejects a red rabbit. If it shows a defect in your code, fix the code; " \
          "if not, fix the poka-yoke or leave it out.\n%<message>s"
        TIMEOUT = "Your poka-yokes took more than %<minutes>s minutes in the green rabbit test, " \
          "the limit in green-rabbit-test-timeout-minutes. If your poka-yokes need longer than that to run once, " \
          "raise the limit, in the configuration file or with --green-rabbit-test-timeout-minutes."
        private_constant(:FAILED, :TIMEOUT)

        def initialize(green_rabbit_test:, messages:, ending:, lost_status: nil)
          super
        end

        def to_s
          failed || past_limit || lost || ProcessEnding.of_green_rabbit_test(messages, ending).to_s
        end

        private def failed
          failure = messages.failure or return
          format(FAILED, poka_yoke: failure.poka_yoke.id, message: failure.failure_message)
        end

        private def past_limit
          return unless ending.timed_out && messages.poka_yokes_started?

          format(TIMEOUT, minutes: green_rabbit_test.timeout_ms / 60_000.0)
        end

        private def lost
          lost_status if ending.lost?
        end

        # @dynamic green_rabbit_test, messages, ending, lost_status
      end
    end
  end
end
