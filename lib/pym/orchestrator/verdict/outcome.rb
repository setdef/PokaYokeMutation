# frozen_string_literal: true

require_relative "../red_rabbit_result"

module PokaYokeMutation
  module Orchestrator
    class Verdict
      class Outcome < Data.define(:status, :status_reason, :rejected_by)
        TIMED_OUT = "Your poka-yokes ran past this red rabbit's time limit of %<limit>s ms, and none of them had " \
          "failed."
        HIT_LIMIT = "Your poka-yokes ran this red rabbit's code %<hits>s times, past its hit limit of %<limit>s, " \
          "which is 100 times as often as the green rabbit test ran it."
        private_constant(:TIMED_OUT, :HIT_LIMIT)

        def self.rejected(failure)
          new(status: "Rejected", status_reason: failure.failure_message, rejected_by: [failure.poka_yoke.id])
        end

        def self.timed_out(limit_ms)
          new(status: "Timeout", status_reason: format(TIMED_OUT, limit: limit_ms))
        end

        def self.past_hit_limit(past)
          new(status: "Timeout", status_reason: format(HIT_LIMIT, hits: past.hits, limit: past.limit))
        end

        def self.falsely_accepted
          new(status: "FalselyAccepted")
        end

        def self.runtime_error(ending)
          new(status: "RuntimeError", status_reason: ending.to_s)
        end

        def initialize(status:, status_reason: nil, rejected_by: [])
          super
        end

        def result(red_rabbit, details)
          RedRabbitResult.new(red_rabbit:, status:, status_reason:, rejected_by:, **details)
        end

        # @dynamic status, status_reason, rejected_by
      end
    end
  end
end
