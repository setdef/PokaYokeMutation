# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/config"
require "pym/shared_kernel/generic/processes/pulse"
require_relative "sample_processes"

module PokaYokeMutation
  module Testing
    module IsolationContract
      # The adapter under test, started for one sample project: it runs the
      # project's runs, and stops the adapter afterwards.
      class Session
        Configure = Orchestrator::Configure
        private_constant(:Configure)

        def initialize(host, sample, concurrency, pulse = SharedKernel::Generic::Processes::Pulse.silent)
          @sample = sample
          @isolation = host.isolation_under_test(sample.cache, sample.root, pulse)
          @isolation.start(Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", concurrency:))
        end

        def results(*batches)
          results = batches.flat_map { |runs| collected(runs) }
          results.to_h { |result| [result.red_rabbit.id, result] }
        ensure
          @isolation.stop
        end

        def running_after_a_raise
          @isolation.run_all(@sample.hanging_runs) { raise(StopIteration) }
        rescue StopIteration
          # Before stop, which would end them anyway.
          SampleProcesses.running(@sample.root)
        ensure
          @isolation.stop
        end

        private def collected(runs)
          results = []
          @isolation.run_all(runs) { |result| results << result }
          results
        end
      end
    end
  end
end
