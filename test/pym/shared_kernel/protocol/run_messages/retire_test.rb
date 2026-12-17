# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/protocol/run_messages/retire"

module PokaYokeMutation
  # The line on which the orchestrator tells the fork parent to end its
  # waiting workers, as the parent tells it from the other lines it reads.
  class RetireTest < Minitest::Test
    Retire = SharedKernel::Protocol::RunMessages::Retire
    private_constant(:Retire)

    parallelize_me!

    def test_the_line_is_a_retirement
      assert(Retire.line?(Retire::LINE))
    end

    def test_no_other_line_is_a_retirement
      lines = ["{\"green_rabbit_test\":{\"timeout_ms\":1}}\n", "[]\n", "true\n"]

      assert_equal([false] * 3, lines.map { |line| Retire.line?(line) })
    end
  end
end
