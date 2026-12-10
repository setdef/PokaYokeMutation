# frozen_string_literal: true

require_relative("../test_helper")
require_relative("stored_runs")
require "fileutils"
require "pym/orchestrator/incremental/store"
require "pym/orchestrator/log"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # What the tests of a store share: a store in a folder of its own, with a log
  # whose lines `logged` gives, its file's path, the values of StoredRuns, and a
  # stand-in for the red rabbit tests.
  # A test class that includes it also includes SampleValues.
  module ::StoreRun
    include StoredRuns

    NOW = Time.utc(2026, 12, 1, 9, 14, 3)
    private_constant(:NOW)

    # Hands each result on to the block, as the isolation adapters do, and
    # records the runs it was given.
    class RedRabbitTests
      attr_reader :given

      def initialize(results)
        @results = results
      end

      def run_all(runs, &)
        @given = runs
        @results.each(&)
      end
    end

    def setup
      @root = Dir.mktmpdir("pym-store-")
      @logged = StringIO.new
      @store = store_with(-> { NOW })
    end

    # A store in the same folder, with the same log, whose clock is `clock`
    # and whose cleanup has `limit`.
    def store_with(clock, limit = Orchestrator::Cleanup::Limit::SYSTEM)
      Orchestrator::Incremental::Store.new(@root, Orchestrator::Log.new(@logged), clock, limit)
    end

    # The lines that the store wrote to its log.
    def logged
      @logged.string
    end

    def teardown
      FileUtils.remove_entry(@root)
    end

    def path
      File.join(@root, "reports", "pym-incremental.json")
    end

    def rerun_with(recall)
      runs = RedRabbitTests.new([red_rabbit_result])
      yielded = []
      recall.run_all([red_rabbit_test], runs) { |result| yielded << result }
      [runs.given, yielded]
    end
  end
end
