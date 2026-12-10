# frozen_string_literal: true

require_relative("../../../support/pipeline_run")
require_relative("../../../support/refused_new_files")
require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/verification"
require "stringio"

module PokaYokeMutation
  # Checks how a pipeline with incremental on stores its results and reuses
  # them, with stand-ins for the isolation adapters, so it runs on every
  # system.
  #
  # This class runs serially because its tests replace `File.open`, which every thread shares.
  class VerificationIncrementalTest < Minitest::Test
    include PipelineRun
    include SampleValues
    include RefusedNewFiles

    def run_twice(between: nil)
      first = StringIO.new
      run_pipeline(Isolations.new(found:), options: { incremental: true }, warnings: first)
      between&.call
      isolations = Isolations.new(found:)
      second = StringIO.new
      run_pipeline(isolations, options: { incremental: true }, warnings: second)
      [first.string, isolations.calls, second.string]
    end

    def test_the_line_that_says_whether_the_run_reuses_the_results_is_written_whatever_the_log_level
      written = StringIO.new
      run_pipeline(Isolations.new(found:), options: { incremental: true }, warnings: StringIO.new, level: "off")
      run_pipeline(Isolations.new(found:), options: { incremental: true }, warnings: written, level: "off")

      assert_match(/^Reusing the stored results of 2 red rabbits from the verification of /, written.string)
    end

    def statuses(reporter)
      reporter.events.last.results.map { |result| [result.red_rabbit.id, result.status] }
    end

    def test_a_second_run_with_nothing_changed_runs_the_green_rabbit_test_and_no_red_rabbit
      _first, calls, = run_twice

      assert_equal(["runtime start", "static start", "runtime green_rabbit_test", "runtime stop", "static stop"], calls)
    end

    def test_the_first_run_says_it_stores_the_results_and_the_second_that_it_reuses_them
      first, _calls, second = run_twice

      assert_includes(
        first,
        "Running every red rabbit through your poka-yokes, and storing the results in " \
          "reports/pym-incremental.json: no results"
      )
      assert_match(/^Reusing the stored results of 2 red rabbits from the verification of /, second)
    end

    def test_the_second_run_reports_the_first_runs_statuses_with_reasons_that_say_they_were_reused
      run_twice
      results = @reporters.first.events.last.results

      assert_equal([[1, "Rejected"], [2, "FalselyAccepted"], [3, "NoControls"]], statuses(@reporters.first))
      assert_equal(
        [true, true, false],
        results.map do |result|
          result.status_reason.to_s.start_with?("Reused from the verification of ")
        end
      )
    end

    def test_the_plan_of_a_run_says_which_red_rabbits_have_a_result_that_it_reuses
      run_twice
      plans = @reporters.first.events.grep(Orchestrator::Events::PlanReady)

      assert_equal([[], [1, 2]], plans.map(&:reused))
    end

    def test_a_changed_file_makes_the_next_run_run_every_red_rabbit_through_the_poka_yokes_again
      _first, calls, second = run_twice(between: -> { File.write(File.join(@root, "lib/cart.rb"), "#{SOURCE}\n") })

      assert_includes(calls, "runtime run_all 1")
      assert_includes(second, ": the files in scope changed since the verification of ")
    end

    def test_a_run_with_force_runs_every_red_rabbit_through_the_poka_yokes_with_nothing_changed_and_says_so
      run_pipeline(Isolations.new(found:), options: { incremental: true })
      forced = Isolations.new(found:)
      said = StringIO.new
      run_pipeline(forced, options: { incremental: true, force: true }, warnings: said)

      assert_includes(forced.calls, "runtime run_all 1")
      assert_includes(
        said.string,
        "Running every red rabbit through your poka-yokes, and storing the results in " \
          "reports/pym-incremental.json: force is true."
      )
    end

    def test_the_run_after_a_run_with_force_reuses_what_it_stored
      run_pipeline(Isolations.new(found:), options: { incremental: true, force: true })
      after = StringIO.new
      run_pipeline(Isolations.new(found:), options: { incremental: true }, warnings: after)

      assert_match(/^Reusing the stored results of 2 red rabbits from the verification of /, after.string)
    end

    def test_a_reports_folder_that_leads_outside_the_root_stops_the_run_before_any_red_rabbit_runs
      outside = Dir.mktmpdir("pym-pipeline-outside-")
      File.symlink(outside, File.join(@root, "reports"))
      isolations = Isolations.new(found:)

      assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { run_pipeline(isolations, options: { incremental: true }) }
      refute(isolations.calls.any? { |call| call.include?("run_all") })
    ensure
      FileUtils.remove_entry(outside)
    end

    def test_a_folder_that_the_system_wont_let_the_run_make_a_file_in_stops_the_run_before_any_red_rabbit_runs
      isolations = Isolations.new(found:)

      refusing_new_files do
        assert_raises(Orchestrator::ProjectOutput::OutputFile::WriteError) { run_pipeline(isolations, options: { incremental: true }) }
      end
      refute(isolations.calls.any? { |call| call.include?("run_all") })
    end

    def test_a_run_that_reuses_every_result_makes_no_file_to_check_that_the_results_can_be_stored
      run_pipeline(Isolations.new(found:), options: { incremental: true })
      isolations = Isolations.new(found:)

      refusing_new_files { run_pipeline(isolations, options: { incremental: true }) }

      refute(isolations.calls.any? { |call| call.include?("run_all") })
    end

    def test_a_run_without_incremental_stores_nothing
      run_pipeline(Isolations.new(found:))

      refute_path_exists(File.join(@root, "reports"))
    end
  end
end
