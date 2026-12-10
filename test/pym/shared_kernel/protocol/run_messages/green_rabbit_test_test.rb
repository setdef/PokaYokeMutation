# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")
require "pym/shared_kernel/protocol/run_messages/green_rabbit_test"

module PokaYokeMutation
  # The green rabbit test as the orchestrator gives it to the fork parent: its time limit,
  # its line on the parent's standard input, and how the parent knows its lines
  # and files.
  class GreenRabbitTestTest < Minitest::Test
    include IsolationStandIns

    GreenRabbitTest = SharedKernel::Protocol::RunMessages::GreenRabbitTest
    private_constant(:GreenRabbitTest)

    def test_a_green_rabbit_test_takes_its_limit_in_whole_milliseconds_rounded_up
      limits = [5, 0.0001, 0].map { |minutes| GreenRabbitTest.within(minutes).timeout_ms }

      assert_equal([300_000, 6, 0], limits)
    end

    def test_a_green_rabbit_test_crosses_to_the_parent_as_one_line_under_its_key
      green_rabbit_test = GreenRabbitTest.within(0.5)

      assert_equal('{"green_rabbit_test":{"timeout_ms":30000}}', green_rabbit_test.to_json)
      assert_equal(green_rabbit_test, GreenRabbitTest.from_line("#{green_rabbit_test.to_json}\n"))
    end

    def test_a_line_that_holds_no_green_rabbit_test_reads_as_none
      assert_equal([nil, nil], [sample_run.to_json, "[1]"].map { |line| GreenRabbitTest.from_line(line) })
    end

    def test_a_green_rabbit_tests_process_has_no_red_rabbit_active
      assert_nil(GreenRabbitTest.within(5).red_rabbit_id)
    end

    def test_the_parent_knows_a_green_rabbit_tests_lines_by_a_key_of_its_own
      assert_equal({ green_rabbit_test: true }.transform_keys(&:to_s), GreenRabbitTest.within(5).relay_key)
    end
  end
end
