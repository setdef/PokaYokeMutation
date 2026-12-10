# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/store_run")
require_relative("../../../test_helper")
require "fileutils"
require "json"
require "minitest/mock"
require "pym/orchestrator/cleanup/limit"

module PokaYokeMutation
  # Checks what a store keeps of a run that a signal or an error stops after
  # some of its runs have ended: the results of those runs, with the run's
  # evidence, so that the next run with nothing changed tests only the rest.
  #
  # This class runs serially because its tests replace `File.rename`, which every thread shares.
  class StoreStopTest < Minitest::Test
    include SampleValues
    include StoreRun

    # Hands the result of each run but the last on to the block, as the
    # isolation adapters do, and then raises `stop`, as a signal or an error
    # ends the run while its last run still runs.
    class StoppedRuns
      attr_reader :given

      def initialize(stop)
        @stop = stop
      end

      def run_all(runs)
        @given = runs
        runs[...-1].each { |run| yield(FalselyAcceptedResults.result(run)) }
        raise(@stop)
      end
    end

    # Gives each run a falsely accepted result.
    module FalselyAcceptedResults
      def self.result(run)
        Orchestrator::RedRabbitResult.unrun(run.red_rabbit, "FalselyAccepted").with(
          controls: run.controls,
          poka_yokes_completed: run.poka_yoke_ids.size,
          duration_ms: 1.0,
          static: run.static
        )
      end
    end

    def runs
      [7, 8, 9].map { |id| red_rabbit_test.with(red_rabbit: red_rabbit.with(id:)) }
    end

    def stopped(stop = Interrupt, store: @store)
      assert_raises(stop) { store.recall(runs, evidence).run_all(runs, StoppedRuns.new(stop)) { nil } }
    end

    def stored_ids
      JSON.parse(File.read(path))["results"].map { |stored| stored["result"]["red_rabbit"]["id"] }
    end

    def test_a_run_that_a_signal_stops_stores_the_results_of_the_runs_that_ended_with_its_evidence
      stopped

      assert_equal([[7, 8], evidence.as_json], [stored_ids, JSON.parse(File.read(path))["evidence"]])
    end

    def test_it_says_how_many_results_it_stored_and_where
      stopped

      assert_equal(
        "Stored in reports/pym-incremental.json the results of 2 red rabbits that pym ran through your poka-yokes " \
          "before a signal stopped pym, for pym to reuse in the next verification.\n",
        logged
      )
    end

    # The red rabbits that the next verification, with nothing changed, gave
    # to its red rabbit tests, and those of the results it yielded.
    def next_run
      rest = StoreRun::RedRabbitTests.new([FalselyAcceptedResults.result(runs.last)])
      yielded = []
      @store.recall(runs, evidence).run_all(runs, rest) { |result| yielded << result }
      [rest.given.map(&:red_rabbit_id), yielded.map { |result| result.red_rabbit.id }]
    end

    def test_the_next_run_with_nothing_changed_runs_only_the_runs_that_did_not_end_through_the_poka_yokes
      stopped

      assert_equal([[9], [7, 8, 9]], next_run)
    end

    def test_a_run_that_a_termination_signal_stops_stores_the_results_of_the_runs_that_ended
      stop = SignalException.new("TERM")
      assert_raises(SignalException) { @store.recall(runs, evidence).run_all(runs, StoppedRuns.new(stop)) { nil } }

      assert_equal([7, 8], stored_ids)
    end

    # Gives each result to the block, as the isolation adapters do, and the
    # block is where the signal comes.
    def test_a_signal_that_comes_while_a_result_is_handled_keeps_that_result
      results = runs.map { |run| FalselyAcceptedResults.result(run) }
      assert_raises(Interrupt) do
        @store.recall(runs, evidence).run_all(runs, StoreRun::RedRabbitTests.new(results)) { raise(Interrupt) }
      end

      assert_equal([7], stored_ids)
    end

    def test_a_run_that_an_error_stops_stores_nothing
      stopped(RuntimeError)

      assert_equal([false, ""], [File.exist?(path), logged])
    end

    def test_a_run_whose_stop_comes_once_the_time_to_clean_up_has_passed_stores_nothing_and_says_so
      clock = [0.0, 31.0].each
      limit = Orchestrator::Cleanup::Limit::Countdown.new(30, clock: -> { clock.next })
      limit.start
      stopped(store: store_with(-> { Time.utc(2026, 12, 1, 9, 14, 3) }, limit))

      refute_path_exists(path)
      assert_equal(
        "Didn't store results in reports/pym-incremental.json: a signal stopped pym, and its 30 seconds " \
          "to clean up ran out before it wrote the file.\n",
        logged
      )
    end

    def test_a_file_that_the_system_refuses_says_so_and_the_signal_still_stops_the_run
      File.stub(:rename, -> (*) { raise(Errno::EACCES, "rename") }) { stopped }

      assert_match(%r{\Apym couldn't write reports/pym-incremental\.json: Permission denied}, logged)
    end

    # Stands for the results that a partial run reuses, and the runs it runs.
    Split = Data.define(:kept, :rest)
    private_constant(:Split)

    # A partial run that reuses the result of the first run, which an
    # earlier run stored, and runs the others.
    def partial
      stored = Orchestrator::Incremental::StoredResult.new(stored_at: "2026-11-30T18:02:44Z", result: red_rabbit_result)
      split = Split.new(kept: [stored], rest: runs.drop(1))
      Orchestrator::Incremental::Partial.new(@store, evidence, split, "2026-11-30 18:02:44 UTC", "")
    end

    def stored_times
      JSON.parse(File.read(path))["results"].to_h { |each| [each["result"]["red_rabbit"]["id"], each["stored_at"]] }
    end

    def test_a_partial_run_that_a_signal_stops_keeps_each_reused_result_with_the_time_of_the_run_that_ran_it
      assert_raises(Interrupt) { partial.run_all(nil, StoppedRuns.new(Interrupt)) { nil } }

      assert_equal({ 7 => "2026-11-30T18:02:44Z", 8 => "2026-12-01T09:14:03Z" }, stored_times)
    end

    # Stands for a run that a signal stops before any of its runs ends.
    class StoppedAtOnce
      def run_all(_runs)
        raise(Interrupt)
      end
    end

    def test_a_partial_run_that_a_signal_stops_before_any_run_ends_leaves_the_file_as_it_was_and_says_nothing
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, "as it was")
      assert_raises(Interrupt) { partial.run_all(nil, StoppedAtOnce.new) { nil } }

      assert_equal(
        ["as it was", ["pym-incremental.json"], ""],
        [File.read(path), Dir.children(File.dirname(path)), logged]
      )
    end

    def test_a_partial_run_says_how_many_results_it_ran_and_not_how_many_it_reused
      assert_raises(Interrupt) { partial.run_all(nil, StoppedRuns.new(Interrupt)) { nil } }

      assert_equal(
        "Stored in reports/pym-incremental.json the results of 1 red rabbit that pym ran through your poka-yokes " \
          "before a signal stopped pym, for pym to reuse in the next verification.\n",
        logged
      )
    end
  end
end
