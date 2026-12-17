# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/messages"

module PokaYokeMutation
  # How the orchestrator reads what a run's process wrote: each message up to
  # the first that is no message.
  class MessagesTest < Minitest::Test
    Isolation = Orchestrator::Isolation
    private_constant(:Isolation)

    Message = SharedKernel::Protocol::RunMessages::Message
    private_constant(:Message)

    parallelize_me!

    include IsolationStandIns

    def line(kind, value)
      "#{JSON.generate({ kind => value })}\n"
    end

    def started(name = "test_value")
      line(:started, sample_poka_yoke(name).as_json)
    end

    def finished(status, name = "test_value")
      line(:finished, sample_result(status, name).as_json)
    end

    def parsed(*lines)
      Isolation::Messages.parse(lines.join)
    end

    def test_the_lines_give_each_result_the_end_and_the_error
      messages = parsed(started, finished("passed"), line(:error, "SystemExit: exit"), line(:ended, true))

      assert_equal(
        [[sample_result("passed")], true, "SystemExit: exit"],
        [messages.results, messages.ended?, messages.error]
      )
      assert_nil(messages.unfinished)
    end

    def test_a_poka_yoke_that_started_and_never_finished_is_unfinished
      messages = parsed(started, finished("passed"), started("test_hangs"))

      assert_equal([sample_poka_yoke("test_hangs"), false, nil], [messages.unfinished, messages.ended?, messages.error])
    end

    def test_a_last_line_with_no_line_break_is_left_out
      messages = parsed(started, finished("failed").chomp)

      assert_equal([[], sample_poka_yoke], [messages.results, messages.unfinished])
    end

    def test_the_messages_end_at_the_first_line_that_is_no_message
      started = line(:started, 3)
      cut = ["Run options: --seed 1\n", line(:unknown, 1), "[1]\n", "{\"started\":1,\"ended\":true}\n", started]
      cut.each do |bad|
        messages = parsed(finished("passed"), bad, finished("failed"), line(:ended, true))

        assert_equal([[sample_result("passed")], false], [messages.results, messages.ended?], bad)
      end
    end

    def test_the_messages_end_at_a_line_that_holds_null_or_false
      %W[null\n false\n].each do |bad|
        messages = parsed(finished("passed"), bad, finished("failed"), line(:ended, true))

        assert_equal([[sample_result("passed")], false], [messages.results, messages.ended?], bad)
      end
    end

    def test_relayed_objects_end_at_the_first_null
      messages = Isolation::Messages.new([JSON.parse(line(:ended, true)), nil, JSON.parse(line(:error, "late"))])

      assert_equal([true, nil], [messages.ended?, messages.error])
    end

    def test_a_whole_line_for_a_poka_yoke_that_started_is_a_start
      assert(Message.started?(started))
    end

    def test_no_other_line_is_a_start
      lines = [finished("passed"), started.chomp, "started\n", "[]\n", line(:ended, true)]

      assert_equal([false] * 5, lines.map { |each_line| Message.started?(each_line) })
    end

    def test_a_whole_line_that_says_a_red_rabbit_test_ended_is_an_end
      assert(Message.ended?(line(:ended, true)))
    end

    def test_no_other_line_is_an_end
      lines = [started, line(:ended, true).chomp, "ended\n", "[]\n", line(:error, "RuntimeError: broken")]

      assert_equal([false] * 5, lines.map { |each_line| Message.ended?(each_line) })
    end

    def test_the_messages_say_whether_a_poka_yoke_started
      assert_equal([true, false], [parsed(started), parsed(line(:ended, true))].map(&:poka_yokes_started?))
    end

    def test_a_line_that_says_the_bundle_cant_be_set_up_is_a_failure_to_load_that_says_what_was_raised
      raised = "Bundler::GemNotFound: Could not find gem 'shop'"
      messages = parsed(line(:bundle_error, raised), line(:error, "SystemExit: exit"))

      assert_equal(SharedKernel::Protocol::RunMessages::BundleFailure.new(raised:), messages.unloaded)
    end

    def test_a_green_rabbit_tests_result_line_gives_what_it_found_and_trusts_the_lines_after_it
      found = SharedKernel::Verification::GreenRabbitTestResult.new(
        results: [sample_result("passed")],
        buckets: {},
        static_bucket: [1],
        files_loaded_in_poka_yokes: [],
        duration_ms: 0.5
      )
      messages = parsed(line(:result, found.as_json), line(:ended, true))

      assert_equal([found, true], [messages.found, messages.ended?])
      assert_nil(parsed(line(:ended, true)).found)
    end
  end
end
