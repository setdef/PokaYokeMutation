# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/store_run")
require_relative("../../../test_helper")
require "json"

module PokaYokeMutation
  # Checks what a store recalls when only the test files changed since the
  # verification that stored its results: it reuses the result of each runtime
  # red rabbit whose controls are all in unchanged files, runs the other red
  # rabbits through the poka-yokes, and stores both, each result with the time
  # of the verification that got it.
  class StorePartialTest < Minitest::Test
    PokaYokeResult = SharedKernel::Verification::PokaYokeResult
    private_constant(:PokaYokeResult)

    parallelize_me!

    include SampleValues
    include StoreRun

    DISCOUNT = "Shop::DiscountTest#test_rate"
    TAX = "Shop::TaxTest#test_rate"
    FILES = { DISCOUNT => "test/shop/discount_test.rb", TAX => "test/shop/tax_test.rb" }.freeze
    FIRST = Time.utc(2026, 12, 1, 9, 14, 3)
    SECOND = Time.utc(2026, 12, 1, 10, 2, 41)
    # Stands for the test files, with the digests and the files that each
    # test rests on that a test gives.
    TestFilesOf = Data.define(:digests, :rests_on)
    RUNNING = "storing the results in reports/pym-incremental.json: only files of poka-yokes changed since the " \
      "verification of 2026-12-01 09:14:03 UTC, so the red rabbits that run through your poka-yokes are those that " \
      "the changed poka-yokes reach, the static ones, and any without a stored result."
    private_constant(:DISCOUNT, :TAX, :FILES, :FIRST, :SECOND, :TestFilesOf, :RUNNING)

    # Gives each run it is given a falsely accepted result, and records the runs.
    class FalselyAcceptedResults
      attr_reader :given

      def self.result(run)
        Orchestrator::RedRabbitResult.unrun(run.red_rabbit, "FalselyAccepted").with(
          controls: run.controls,
          poka_yokes_completed: run.poka_yoke_ids.size,
          duration_ms: 1.0,
          static: run.static
        )
      end

      def run_all(runs)
        @given = runs
        runs.each { |run| yield(FalselyAcceptedResults.result(run)) }
      end
    end

    def setup
      super
      times = [FIRST, SECOND]
      @store = store_with(-> { (times.size > 1) ? times.shift : times.first })
    end

    def run_of(id, *poka_yokes, static: false)
      red_rabbit_test.with(red_rabbit: red_rabbit.with(id:), static:, poka_yoke_ids: poka_yokes, controls: poka_yokes)
    end

    def runs
      [run_of(1, DISCOUNT), run_of(2, TAX), run_of(3, DISCOUNT, TAX, static: true)]
    end

    def found
      results = FILES.map do |id, file|
        poka_yoke = SharedKernel::Verification::PokaYoke.new(id:, name: "test_rate", file:, location: nil)
        PokaYokeResult.new(poka_yoke:, status: "passed", failure_message: nil, duration_ms: 1.0)
      end
      found = { results:, buckets: { DISCOUNT => [1], TAX => [2] }, static_bucket: [3], duration_ms: 2.0 }
      SharedKernel::Verification::GreenRabbitTestResult.new(**found, files_loaded_in_poka_yokes: [])
    end

    def suite(digests = { FILES[DISCOUNT] => "a" * 64, FILES[TAX] => "b" * 64 })
      rests_on = FILES.transform_values { |file| [file] }
      Orchestrator::Incremental::Suite.of(TestFilesOf.new(digests:, rests_on:), found)
    end

    def with_suite(suite)
      evidence.with(suite:)
    end

    def tax_changed
      with_suite(suite({ FILES[DISCOUNT] => "a" * 64, FILES[TAX] => "c" * 64 }))
    end

    def run_with(recall)
      falsely_accepted_results = FalselyAcceptedResults.new
      yielded = []
      recall.run_all(runs, falsely_accepted_results) { |result| yielded << result }
      [falsely_accepted_results.given, yielded]
    end

    def first_run
      run_with(@store.recall(runs, with_suite(suite)))
    end

    def test_only_the_red_rabbits_that_a_changed_test_file_reaches_and_the_static_red_rabbits_are_run
      first_run
      given, yielded = run_with(@store.recall(runs, tax_changed))

      assert_equal([[2, 3], [1, 2, 3]], [given.map(&:red_rabbit_id), yielded.map { |result| result.red_rabbit.id }])
      reused = "Reused from the verification of 2026-12-01 09:14:03 UTC."

      assert_equal([true, false, false], yielded.map { |result| result.status_reason.to_s.start_with?(reused) })
    end

    def test_the_line_says_how_many_results_are_reused_and_how_many_red_rabbits_are_run_and_why
      first_run

      assert_equal(
        "Reusing the stored results of 1 red rabbit from the verification of 2026-12-01 09:14:03 UTC, running 2 red " \
          "rabbits through your poka-yokes, and #{RUNNING}",
        @store.recall(runs, tax_changed).line
      )
    end

    def stored
      JSON.parse(File.read(path))
    end

    def test_the_results_are_stored_each_with_the_time_of_the_run_that_ran_it
      first_run
      run_with(@store.recall(runs, tax_changed))
      file = stored
      times = file["results"].to_h { |each| [each["result"]["red_rabbit"]["id"], each["stored_at"]] }
      expected = { 1 => "2026-12-01T09:14:03Z", 2 => "2026-12-01T10:02:41Z", 3 => "2026-12-01T10:02:41Z" }

      assert_equal([expected, tax_changed.as_json], [times, file["evidence"]])
    end

    def test_a_later_run_with_nothing_changed_reuses_results_from_both_runs_and_says_so
      first_run
      run_with(@store.recall(runs, tax_changed))

      origin = "from the verifications of 2026-12-01 09:14:03 UTC to 2026-12-01 10:02:41 UTC: "

      assert_includes(@store.recall(runs, tax_changed).line, "Reusing the stored results of 3 red rabbits #{origin}")
    end

    def test_a_stored_result_that_does_not_fit_its_run_is_run_again
      first_run
      rejected = stored
      rejected["results"].each { |each| each["result"]["status"] = "Rejected" }
      File.write(path, JSON.generate(rejected))
      given, = run_with(@store.recall(runs, tax_changed))

      assert_equal([1, 2, 3], given.map(&:red_rabbit_id))
    end

    def test_a_poka_yoke_of_an_unchanged_file_that_the_green_rabbit_test_found_otherwise_makes_every_red_rabbit_run
      first_run
      other = with_suite(suite.with(poka_yokes: suite.poka_yokes.reverse))

      reason = /\ARunning every red rabbit .*: the poka-yokes that pym found in the green rabbit test, .* since /

      assert_match(reason, @store.recall(runs, other).line)
    end
  end
end
