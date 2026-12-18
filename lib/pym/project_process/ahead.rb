# frozen_string_literal: true

require_relative "finisher"
require_relative "fresh_details"
require_relative "loaded_poka_yokes"
require_relative "released_tests"
require_relative "runtime"
require_relative "worker_loop"

module PokaYokeMutation
  module ProjectProcess
    class Ahead
      def self.build(runner, details)
        run, results, groups = FreshDetails.of(details)
        new(runner, run, results, groups)
      end

      def initialize(runner, run_path, results_path, groups = NewGroups.new(SharedKernel::Generic::Processes::RecordedGroups.new(nil)))
        @runner = runner
        @run_path = run_path
        @results_path = results_path
        @groups = groups
      end

      def call(tests = ReleasedTests.taken($stdin, $stdout, @run_path), finisher = Finisher.new, runtime = Runtime)
        report = tests.opened(@results_path)
        # The worker ends the process as the finisher does, so that a test's stand-in stands for both.
        finisher.call(report) { serve(tests, report, WorkerLoop.new(@runner, tests, finisher.process, runtime)) }
      ensure
        # Only where the process goes on, as under a test's stand-in for the finisher: exit! ends
        # it otherwise.
        tests.close
      end

      private def serve(tests, report, worker)
        tests.start
        @groups.install
        LoadedPokaYokes.of(@runner, report)
        worker.call(report)
      end
    end
  end
end
