# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/store_run")
require_relative("../../../test_helper")
require "fileutils"
require "json"
require "stringio"

module PokaYokeMutation
  # Checks where a store keeps a run's results, and what it recalls for the
  # next run: the results to reuse, or why it can't reuse them.
  class StoreTest < Minitest::Test
    parallelize_me!

    include SampleValues
    include StoreRun

    def test_with_no_file_it_recalls_a_rerun_that_says_none_is_stored
      line = @store.recall([red_rabbit_test], evidence).line

      assert_equal(
        "Running every red rabbit through your poka-yokes, and storing the results in reports/pym-incremental.json: " \
          "no results are stored there yet.",
        line
      )
    end

    def test_a_rerun_runs_every_run_yields_each_result_and_stores_them_with_the_evidence_and_the_time
      given, yielded = rerun_with(@store.recall([red_rabbit_test], evidence))
      stored = JSON.parse(File.read(path))

      assert_equal([[red_rabbit_test], [red_rabbit_result]], [given, yielded])
      assert_equal(
        [PokaYokeMutation::VERSION, "2026-12-01T09:14:03Z", evidence.as_json],
        stored.values_at("pym", "stored_at", "evidence")
      )
    end

    def test_after_a_rerun_the_same_evidence_recalls_a_reuse_that_says_so
      rerun_with(@store.recall([red_rabbit_test], evidence))

      assert_equal(
        "Reusing the stored results of 1 red rabbit from the verification of 2026-12-01 09:14:03 UTC: none of the " \
          "files, options, or Ruby that those results rest on has changed, so pym doesn't run those red rabbits " \
          "through your poka-yokes again.",
        @store.recall([red_rabbit_test], evidence).line
      )
    end

    def test_a_reuse_runs_nothing_and_yields_the_results_marked_as_reused
      rerun_with(@store.recall([red_rabbit_test], evidence))
      given, yielded = rerun_with(@store.recall([red_rabbit_test], evidence))
      reason = "Reused from the verification of 2026-12-01 09:14:03 UTC.\nExpected 90, got 100"

      assert_equal([nil, [reason]], [given, yielded.map(&:status_reason)])
    end

    def test_after_a_rerun_other_evidence_recalls_a_rerun_that_says_what_changed
      rerun_with(@store.recall([red_rabbit_test], evidence))

      assert_match(
        /: the files in scope changed since the verification of 2026-12-01 09:14:03 UTC\.\z/,
        @store.recall([red_rabbit_test], evidence(scope: "b" * 64)).line
      )
    end

    def test_a_reports_folder_that_leads_outside_the_root_is_refused_before_any_red_rabbit_runs
      outside = Dir.mktmpdir("pym-store-outside-")
      File.symlink(outside, File.join(@root, "reports"))

      error = assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { @store.keep_inside }

      refusal = /\Apym won't write .* outside the project's root\. .* or set incremental to false\.\z/

      assert_match(refusal, error.message)
    ensure
      FileUtils.remove_entry(outside)
    end

    def other_run
      red_rabbit_test.with(red_rabbit: red_rabbit.with(id: 8))
    end

    # A run with the same evidence as the stored results, and one more run than
    # they hold.
    def one_more
      rerun_with(@store.recall([red_rabbit_test], evidence))
      @store.recall([red_rabbit_test, other_run], evidence)
    end

    def reuses(results)
      results.map do |result|
        [result.red_rabbit.id, result.status_reason.start_with?("Reused from the verification of ")]
      end
    end

    def test_a_run_whose_result_the_file_lacks_is_run_and_the_stored_results_are_reused
      runs = RedRabbitTests.new([red_rabbit_result.with(red_rabbit: other_run.red_rabbit)])
      yielded = []
      one_more.run_all([red_rabbit_test, other_run], runs) { |result| yielded << result }

      assert_equal([[other_run], [[7, true], [8, false]]], [runs.given, reuses(yielded)])
    end

    def test_the_line_says_that_the_file_holds_no_results_for_the_red_rabbits_that_it_runs_through_the_poka_yokes
      assert_equal(
        "Reusing the stored results of 1 red rabbit from the verification of 2026-12-01 09:14:03 UTC, running 1 red " \
          "rabbit through your poka-yokes, and storing the results in reports/pym-incremental.json: none of the " \
          "files, options, or Ruby that the stored results rest on has changed since the verification of 2026-12-01 " \
          "09:14:03 UTC, but the file doesn't hold results for these red rabbits.",
        one_more.line
      )
    end
  end
end
