# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Baseline < Data.define(:run, :alone_ms)
        def self.on_unchanged_code(held, number, width)
          # No switch holds an ID below 1, so the held red rabbit test's poka-yokes run with
          # no red rabbit active. Its limit leaves room for the slowdown it
          # measures.
          held.with(red_rabbit: held.red_rabbit.with(id: -number), timeout_ms: held.timeout_ms * width)
        end

        def slowdown(result)
          # Only a baseline whose poka-yokes all accepted the code ran them all,
          # and a time of 0 in the green rabbit test can't give a ratio.
          taken = result.duration_ms if result.status == "FalselyAccepted"
          (taken && alone_ms.positive?) ? [taken / alone_ms] : []
        end

        # @dynamic run, alone_ms
      end
    end
  end
end
