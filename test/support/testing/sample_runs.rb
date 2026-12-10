# frozen_string_literal: true

require_relative("../../test_helper")

module PokaYokeMutation
  module Testing
    # The log of the sample suite's runs: each test of the sample suite of
    # `TestRunnerContract` records its role here when it starts, so the contract
    # can tell which tests really ran, how often, and in what order, whatever
    # results the adapter returns. Every method may be called from any thread.
    # `take` returns every role recorded since the last call, oldest first, and
    # forgets them; `count` says how many are recorded.
    module SampleRuns
      RUNS = Thread::Queue.new
      private_constant(:RUNS)

      def self.ran(role)
        RUNS << role
        nil
      end

      def self.take
        Array.new(RUNS.size) { RUNS.pop }
      end

      def self.count
        RUNS.size
      end
    end
  end
end
