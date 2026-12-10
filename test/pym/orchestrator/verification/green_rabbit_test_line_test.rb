# frozen_string_literal: true

require_relative("../../../support/pipeline_run")
require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/isolation/green_rabbit_test_error"
require "pym/orchestrator/verification/green_rabbit_test_line"
require "stringio"

module PokaYokeMutation
  # Checks the line that `pym` writes once the green rabbit test has passed,
  # with stand-ins for the isolation adapters, so it runs on every system.
  class VerificationGreenRabbitTestLineTest < Minitest::Test
    parallelize_me!

    include PipelineRun
    include SampleValues

    LINE = "In the green rabbit test, 1 poka-yoke accepted your unchanged code in 0 seconds: 0 ms inside " \
      "the poka-yoke and 1 ms outside it, which pym adds to each red rabbit's time limit.\n"
    public_constant(:LINE)

    def test_a_green_rabbit_test_that_passed_writes_one_line_that_says_how_many_poka_yokes_ran_and_how_long_they_took
      warnings = StringIO.new
      run_pipeline(Isolations.new(found:), warnings:)

      assert_equal(LINE, warnings.string)
    end

    def test_the_line_comes_once_for_the_green_rabbit_test_and_not_for_each_red_rabbit
      warnings = StringIO.new
      run_pipeline(Isolations.new(found:), warnings:)

      assert_equal(1, warnings.string.lines.size)
    end

    def test_that_line_is_a_log_message_at_info_so_a_log_at_warn_leaves_it_out
      warnings = StringIO.new
      run_pipeline(Isolations.new(found:), warnings:, level: "warn")

      assert_empty(warnings.string)
    end

    def test_a_green_rabbit_test_that_found_no_poka_yoke_writes_no_such_line
      warnings = StringIO.new
      run_pipeline(Isolations.new(found: found_no_test), options: { allow_empty: true }, warnings:)

      refute_match(/passed/, warnings.string)
    end

    def test_a_green_rabbit_test_that_failed_writes_no_such_line
      warnings = StringIO.new
      isolations = Isolations.new(
        found:,
        green_rabbit_test_raises: Orchestrator::Isolation::GreenRabbitTestError.new("A test failed.")
      )
      assert_raises(Orchestrator::Isolation::GreenRabbitTestError) { run_pipeline(isolations, warnings:) }

      assert_empty(warnings.string)
    end

    def test_the_line_says_the_time_in_whole_seconds_and_the_milliseconds_of_the_poka_yokes_and_the_runner_between_them
      assert_equal(
        "In the green rabbit test, 3 poka-yokes accepted your unchanged code in 12 seconds: " \
          "11500 ms inside the poka-yokes and 650 ms outside them, which pym adds to each red rabbit's time limit.",
        line(durations: [4000.4, 3500.0, 4000.0], duration_ms: 12_150.0)
      )
    end

    def test_the_time_is_in_minutes_and_seconds_from_a_minute_on
      assert_equal(
        "In the green rabbit test, 2 poka-yokes accepted your unchanged code in 3 minutes and 12 seconds: " \
          "188000 ms inside the poka-yokes and 4000 ms outside them, which pym adds to each red rabbit's time limit.",
        line(durations: [100_000.0, 88_000.0], duration_ms: 192_000.0)
      )
    end

    def test_a_whole_number_of_minutes_still_gives_the_seconds
      assert_equal(
        "In the green rabbit test, 2 poka-yokes accepted your unchanged code in 1 minute and 0 seconds: " \
          "59000 ms inside the poka-yokes and 1000 ms outside them, which pym adds to each red rabbit's time limit.",
        line(durations: [30_000.0, 29_000.0], duration_ms: 60_000.0)
      )
    end

    def test_a_second_and_a_poka_yoke_are_singular
      assert_equal(
        "In the green rabbit test, 1 poka-yoke accepted your unchanged code in 1 second: " \
          "900 ms inside the poka-yoke and 100 ms outside it, which pym adds to each red rabbit's time limit.",
        line(durations: [900.0], duration_ms: 1000.0)
      )
    end

    def test_the_overhead_is_never_below_zero_as_it_is_never_below_zero_in_the_time_limit_of_a_run
      assert_equal(
        "In the green rabbit test, 1 poka-yoke accepted your unchanged code in 0 seconds: " \
          "5 ms inside the poka-yoke and 0 ms outside it, which pym adds to each red rabbit's time limit.",
        line(durations: [5.0], duration_ms: 4.0)
      )
    end

    private def line(durations:, duration_ms:)
      passed = sample_result(status: "passed", failure_message: nil)
      results = durations.map { |duration| passed.with(duration_ms: duration) }
      Orchestrator::Verification::GreenRabbitTestLine.new(green_rabbit_test_result.with(results:, duration_ms:)).to_s
    end
  end
end
