# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/protocol/run_messages/slot"

module PokaYokeMutation
  # Which slot a run takes: the lowest number from 0 that no run holds.
  class SlotTest < Minitest::Test
    parallelize_me!

    def test_the_first_run_takes_zero
      assert_equal(0, SharedKernel::Protocol::RunMessages::Slot.lowest_free([]))
    end

    def test_a_run_takes_the_number_after_those_held_when_none_below_is_free
      assert_equal(3, SharedKernel::Protocol::RunMessages::Slot.lowest_free([2, 0, 1]))
    end

    def test_a_run_takes_a_number_that_a_run_gave_back_before_any_higher_one
      assert_equal(1, SharedKernel::Protocol::RunMessages::Slot.lowest_free([0, 2, 3]))
    end

    def test_a_run_that_holds_no_slot_holds_no_number
      assert_equal(0, SharedKernel::Protocol::RunMessages::Slot.lowest_free([nil, 1]))
    end
  end
end
