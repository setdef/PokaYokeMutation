# frozen_string_literal: true

require_relative("../../../test_helper")
require "minitest/mock"
require "pym/orchestrator/process_control/read_deadline"

module PokaYokeMutation
  # This class runs serially because its tests replace `Process.clock_gettime`, which every thread shares.
  class ReadDeadlineTest < Minitest::Test
    Deadline = Orchestrator::ProcessControl::ReadDeadline
    private_constant(:Deadline)

    def test_it_has_nearly_all_its_time_left_at_the_start
      assert_in_delta(60.0, Deadline.new(60.0).left, 1.0)
    end

    def test_it_has_nothing_left_once_the_time_is_up
      assert_in_delta(0.0, Deadline.new(-1.0).left)
    end

    def test_a_renewed_deadline_has_all_its_time_left_again
      ticks = [10.0, 50.0, 50.0].each
      left = Process.stub(:clock_gettime, -> (*) { ticks.next }) { Deadline.new(60.0).renewed.left }

      assert_in_delta(60.0, left)
    end
  end
end
