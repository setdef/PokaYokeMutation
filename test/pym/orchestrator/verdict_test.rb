# frozen_string_literal: true

require_relative("../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/messages"
require "pym/orchestrator/verdict"
require "pym/shared_kernel/generic/processes/ending"

module PokaYokeMutation
  # How a run's messages and its process's ending become its status.
  class VerdictTest < Minitest::Test
    include ParallelIsolationStandIns

    PokaYoke = SharedKernel::Verification::PokaYoke
    PokaYokeResult = SharedKernel::Verification::PokaYokeResult
    private_constant(:PokaYoke, :PokaYokeResult)

    KINDS = { PokaYoke => "started", PokaYokeResult => "finished" }.freeze
    NONE_OF_ONE = "after 0 of the red rabbit's 1 controls finished"
    private_constant(:KINDS, :NONE_OF_ONE)

    def ending(exit_status: 0, signal: nil, timed_out: false)
      SharedKernel::Generic::Processes::Ending.new(exit_status:, signal:, timed_out:, duration_ms: 12.5, errors: "")
    end

    def rejected_by_signal(timed_out: false)
      ending(exit_status: nil, signal: "KILL", timed_out:)
    end

    def messages(*values)
      objects = values.map do |value|
        (value == :ended) ? { ended: true } : { KINDS[value.class] => value.as_json }
      end
      Orchestrator::Isolation::Messages.new(objects.map { |object| JSON.parse(JSON.generate(object)) })
    end

    def judged(said, end_of_process, run = sample_run)
      Orchestrator::Verdict.new(run, said, end_of_process).result
    end

    def test_a_failed_poka_yoke_rejects_the_red_rabbit_whatever_the_process_did_after_it
      failed = sample_result("failed", failure_message: "Expected 90")
      [ending, ending(exit_status: 1), rejected_by_signal(timed_out: true)].each do |end_of_process|
        result = judged(messages(sample_poka_yoke, failed), end_of_process)

        assert_equal(
          ["Rejected", "Expected 90", ["SampleTest#test_value"], 1],
          [result.status, result.status_reason, result.rejected_by, result.poka_yokes_completed]
        )
      end
    end

    def test_a_run_past_its_time_limit_with_no_failure_times_out
      result = judged(messages(sample_poka_yoke), rejected_by_signal(timed_out: true), sample_run(timeout_ms: 1500))

      reason = "Your poka-yokes ran past this red rabbit's time limit of 1500 ms, and none of them had failed."

      assert_equal(["Timeout", reason, []], [result.status, result.status_reason, result.rejected_by])
    end

    def test_a_run_past_its_time_before_any_poka_yoke_started_is_a_runtime_error
      result = judged(messages, rejected_by_signal(timed_out: true))

      reason = "The red rabbit test's process didn't start a poka-yoke within 300 seconds, so pym can't tell " \
        "whether a control rejects the red rabbit."

      assert_equal(["RuntimeError", reason], [result.status, result.status_reason])
    end

    def test_a_timed_out_run_counts_the_poka_yokes_that_finished_before_its_time_ended
      said = messages(sample_poka_yoke, sample_result("passed"), sample_poka_yoke("test_hangs"))
      result = judged(said, rejected_by_signal(timed_out: true))

      assert_equal(["Timeout", 1], [result.status, result.poka_yokes_completed])
    end

    def test_a_poka_yoke_that_skipped_under_the_red_rabbit_does_not_reject_it_as_in_strykerjs
      result = judged(messages(sample_poka_yoke, sample_result("skipped"), :ended), ending)

      assert_equal(
        ["FalselyAccepted", nil, [], 0],
        [result.status, result.status_reason, result.rejected_by, result.poka_yokes_completed]
      )
    end

    def test_a_run_that_ended_with_every_poka_yoke_passed_and_a_clean_exit_is_falsely_accepted
      result = judged(messages(sample_poka_yoke, sample_result("passed"), :ended), ending)

      assert_equal(
        ["FalselyAccepted", nil, 1, 12.5],
        [result.status, result.status_reason, result.poka_yokes_completed, result.duration_ms]
      )
      assert_equal(["SampleTest#test_value"], result.controls)
    end

    def test_a_run_that_falls_short_of_being_falsely_accepted_is_a_runtime_error
      passed = sample_result("passed")
      two = sample_run(poka_yoke_ids: %w[SampleTest#test_value SampleTest#test_other])
      statuses = [
        judged(messages(passed), ending),
        judged(messages(passed, :ended), ending(exit_status: 1)),
        judged(messages(passed, :ended), ending, two),
  ].map(&:status)

      assert_equal(["RuntimeError"] * 3, statuses)
    end

    def test_a_runtime_error_gives_the_error_the_process_wrote
      said = Orchestrator::Isolation::Messages.new([JSON.parse(JSON.generate({ error: "SystemExit: exit" }))])

      assert_equal("SystemExit: exit", judged(said, ending(exit_status: 1)).status_reason)
    end

    def test_a_runtime_error_otherwise_says_how_the_process_ended_and_during_which_poka_yoke
      signaled = judged(messages(sample_poka_yoke), ending(exit_status: nil, signal: "SEGV")).status_reason
      exited = judged(messages, ending(exit_status: 3)).status_reason

      assert_equal(
        "The red rabbit test's process was ended by signal SEGV #{NONE_OF_ONE}, while SampleTest#test_value ran.",
        signaled
      )
      assert_equal("The red rabbit test's process exited with status 3 #{NONE_OF_ONE}.", exited)
    end

    def test_a_runtime_error_ends_with_the_end_of_standard_error
      said = Orchestrator::Isolation::Messages.new([JSON.parse(JSON.generate({ error: "SystemExit: exit" }))])
      stderr = ending(exit_status: 1).with(errors: "warning: one\n[BUG] two\n")

      assert_equal("SystemExit: exit\nwarning: one\n[BUG] two", judged(said, stderr).status_reason)
    end

    def test_a_result_has_the_controls_that_its_run_lists
      said = messages(sample_poka_yoke, sample_result("passed"), :ended)
      runtime = judged(said, ending, sample_run(controls: ["SampleTest#test_value"]))
      static = judged(said, ending, sample_run(static: true, controls: ["SampleTest#test_other"]))

      assert_equal(
        [["SampleTest#test_value"], false, ["SampleTest#test_other"], true],
        [runtime.controls, runtime.static, static.controls, static.static]
      )
    end
  end
end
