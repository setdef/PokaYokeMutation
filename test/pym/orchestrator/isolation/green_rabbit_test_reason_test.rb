# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/green_rabbit_test_reason"
require "pym/orchestrator/isolation/messages"
require "pym/shared_kernel/generic/processes/ending"
require "pym/shared_kernel/protocol/run_messages/green_rabbit_test"

module PokaYokeMutation
  # What a green rabbit test that didn't pass says, for a process whose status
  # Ruby lost when the reason has words for it, and when it has none.
  class GreenRabbitTestReasonTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    def ending(exit_status: nil, timed_out: false)
      SharedKernel::Generic::Processes::Ending.new(exit_status:, signal: nil, timed_out:, duration_ms: 12.5, errors: "")
    end

    def messages(*objects)
      Orchestrator::Isolation::Messages.new(objects.map { |object| JSON.parse(JSON.generate(object)) })
    end

    def reason(said, end_of_process, lost_status: nil)
      green_rabbit_test = SharedKernel::Protocol::RunMessages::GreenRabbitTest.within(5)
      Orchestrator::Isolation::GreenRabbitTestReason.new(
        green_rabbit_test:,
        messages: said,
        ending: end_of_process,
        lost_status:
      ).to_s
    end

    def test_a_status_that_ruby_lost_is_said_as_it_is_when_the_reason_has_no_words_for_it
      assert_equal("The green rabbit test's process ended, and Ruby lost its status.", reason(messages, ending))
    end

    def test_a_status_that_ruby_lost_is_said_in_the_words_that_the_reason_has_for_it
      assert_equal("The parent lost it.", reason(messages, ending, lost_status: "The parent lost it."))
    end

    def test_a_false_alarm_says_what_to_do_whether_the_code_or_the_poka_yoke_is_wrong
      result = sample_result("failed", failure_message: "Expected 90")
      failed = [{ started: sample_poka_yoke.as_json }, { finished: result.as_json }]

      assert_equal(
        "False alarm in the green rabbit test: the poka-yoke SampleTest#test_value rejected your unchanged code, so " \
          "it can't show whether it rejects a red rabbit. If it shows a defect in your code, fix the code; if not, " \
          "fix the poka-yoke or leave it out.\nExpected 90",
        reason(messages(*failed), ending)
      )
    end

    def test_a_failed_poka_yoke_comes_before_a_status_that_ruby_lost
      result = sample_result("failed", failure_message: "Expected 90")
      failed = [{ started: sample_poka_yoke.as_json }, { finished: result.as_json }]

      assert_match(
        /the poka-yoke SampleTest#test_value rejected your unchanged code/,
        reason(messages(*failed), ending, lost_status: "The parent lost it.")
      )
    end

    def test_an_exit_status_is_said_as_it_is_when_the_reason_has_words_for_a_lost_status
      said = messages({ started: sample_poka_yoke.as_json })

      assert_equal(
        "The green rabbit test's process exited with status 3, while SampleTest#test_value ran.",
        reason(said, ending(exit_status: 3), lost_status: "The parent lost it.")
      )
    end

    def test_a_green_rabbit_test_past_its_limit_names_the_option_even_when_the_reason_has_words_for_a_lost_status
      said = messages({ started: sample_poka_yoke.as_json })

      assert_equal(
        "Your poka-yokes took more than 5.0 minutes in the green rabbit test, the limit in " \
          "green-rabbit-test-timeout-minutes. If your poka-yokes need longer than that to run once, raise the " \
          "limit, in the configuration file or with --green-rabbit-test-timeout-minutes.",
        reason(said, ending(timed_out: true), lost_status: "The parent lost it.")
      )
    end
  end
end
