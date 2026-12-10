# frozen_string_literal: true

require_relative("../../../support/pipeline_run")
require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/verification"
require "stringio"

module PokaYokeMutation
  # Checks what the pipeline does with a green rabbit test that found no
  # poka-yoke, with stand-ins for the isolation adapters, so it runs on every
  # system.
  class VerificationNoTestTest < Minitest::Test
    Events = Orchestrator::Events
    Verification = Orchestrator::Verification
    private_constant(:Events, :Verification)

    parallelize_me!

    include PipelineRun
    include SampleValues

    def test_a_green_rabbit_test_that_found_no_poka_yoke_stops_the_run_before_any_red_rabbit_runs
      isolations = Isolations.new(found: found_no_test)

      error = assert_raises(Verification::NoPokaYokeError) { run_pipeline(isolations) }

      assert_equal(
        ["runtime start", "static start", "runtime green_rabbit_test", "runtime stop", "static stop"],
        isolations.calls
      )
      assert_match(/didn't find a poka-yoke.*minitest\.test-files.*--allow-empty/m, error.message)
    end

    def test_the_message_of_a_minitest_run_names_the_minitest_test_files_option_as_the_likeliest_cause
      error = assert_raises(Verification::NoPokaYokeError) { run_pipeline(Isolations.new(found: found_no_test)) }

      assert_equal(
        "pym didn't find a poka-yoke in the green rabbit test, so it has none to run red rabbits through. The " \
          "likeliest cause is a pattern in minitest.test-files that doesn't match any file: check the patterns. To " \
          "accept that, and end the verification with status 0 and without a log, turn on allow-empty, in the " \
          "configuration file or with --allow-empty.",
        error.message
      )
    end

    def test_the_message_of_an_rspec_run_names_what_the_rspec_runner_reads_and_not_the_minitest_option
      error = assert_raises(Verification::NoPokaYokeError) do
        run_pipeline(Isolations.new(found: found_no_test), options: { test_runner: "rspec" })
      end

      assert_match(/likeliest.* in rspec\.test-files.*\.rspec.*SPEC_OPTS.*spec folder.*--allow-empty/m, error.message)
      refute_match(/minitest/, error.message)
    end

    def test_the_message_of_a_run_with_a_runner_that_the_message_knows_nothing_of_is_true_for_any_runner
      error = assert_raises(Verification::NoPokaYokeError) do
        run_pipeline(Isolations.new(found: found_no_test), options: { test_runner: "cucumber" })
      end

      assert_match(/where the test runner looks.*--allow-empty/m, error.message)
      refute_match(/minitest|rspec/i, error.message)
    end

    def test_a_run_that_stopped_for_want_of_a_poka_yoke_is_aborted_with_that_error_and_never_completes
      assert_raises(Verification::NoPokaYokeError) { run_pipeline(Isolations.new(found: found_no_test)) }
      events = @reporters.first.events

      assert_equal([Events::SourcesRead, Events::GreenRabbitTestCompleted, Events::RunAborted], events.map(&:class))
      assert_instance_of(Verification::NoPokaYokeError, events.last.error)
    end

    def test_every_reporter_hears_that_a_green_rabbit_test_that_found_no_poka_yoke_completed_before_the_run_is_aborted
      assert_raises(Verification::NoPokaYokeError) { run_pipeline(Isolations.new(found: found_no_test)) }
      green_rabbit_test = @reporters.map { |reporter| reporter.events.grep(Events::GreenRabbitTestCompleted).first }

      assert_equal([found_no_test] * 2, green_rabbit_test.map(&:result))
    end

    def test_a_green_rabbit_test_that_found_no_poka_yoke_ends_the_run_with_no_red_rabbit_run_when_allow_empty_is_true
      isolations = Isolations.new(found: found_no_test)
      run_pipeline(isolations, options: { allow_empty: true })

      assert_equal(
        ["runtime start", "static start", "runtime green_rabbit_test", "runtime stop", "static stop"],
        isolations.calls
      )
    end

    def test_such_a_run_tells_the_reporters_only_of_the_files_read_and_the_green_rabbit_test
      run_pipeline(Isolations.new(found: found_no_test), options: { allow_empty: true })

      assert_equal([Events::SourcesRead, Events::GreenRabbitTestCompleted], @reporters.first.events.map(&:class))
    end

    def test_such_a_run_has_no_miss_rate_for_andon_to_judge
      assert_nil(run_pipeline(Isolations.new(found: found_no_test), options: { allow_empty: true }))
    end

    def test_such_a_run_writes_one_line_to_the_warnings_stream_that_says_why_it_ran_no_red_rabbit
      warnings = StringIO.new
      run_pipeline(Isolations.new(found: found_no_test), options: { allow_empty: true }, warnings:)

      assert_equal(
        "pym didn't find a poka-yoke in the green rabbit test. As allow-empty is on, it ends the verification " \
          "without running red rabbits through poka-yokes or writing a log.\n",
        warnings.string
      )
    end

    def test_that_line_is_a_log_message_at_info_so_a_log_at_warn_leaves_it_out
      warnings = StringIO.new
      run_pipeline(Isolations.new(found: found_no_test), options: { allow_empty: true }, warnings:, level: "warn")

      assert_empty(warnings.string)
    end

    def test_a_run_that_ran_its_red_rabbits_does_not_say_that_it_ran_none
      warnings = StringIO.new
      run_pipeline(Isolations.new(found:), options: { allow_empty: true }, warnings:)

      refute_match(/without running red rabbits/, warnings.string)
    end
  end
end
