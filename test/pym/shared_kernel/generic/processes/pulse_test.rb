# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/generic/processes/pulse"

module PokaYokeMutation
  # How a pulse counts: it is due an interval after it starts or beats, on the
  # clock it is given, and it never waits.
  class PulseTest < Minitest::Test
    parallelize_me!

    Pulse = SharedKernel::Generic::Processes::Pulse
    private_constant(:Pulse)

    def setup
      @now = 100.0
      @beats = 0
    end

    def pulse(interval = 10)
      Pulse.new(interval, clock: -> { @now }) { @beats += 1 }
    end

    def test_it_is_due_an_interval_after_it_starts
      pulse = pulse()
      @now += 3

      assert_in_delta(7.0, pulse.wake_in)
    end

    def test_it_has_no_time_left_once_it_is_due
      pulse = pulse()
      @now += 25

      assert_in_delta(0.0, pulse.wake_in)
    end

    def test_it_beats_nothing_before_it_is_due
      pulse = pulse()
      @now += 9.9
      pulse.beat_if_due

      assert_equal(0, @beats)
    end

    def test_it_beats_once_when_it_is_due_and_is_next_due_an_interval_later
      pulse = pulse()
      @now += 10
      pulse.beat_if_due

      assert_equal([1, 10.0], [@beats, pulse.wake_in])
    end

    def test_a_wait_that_overran_the_interval_costs_one_beat
      pulse = pulse()
      @now += 35
      pulse.beat_if_due
      pulse.beat_if_due

      assert_equal([1, 10.0], [@beats, pulse.wake_in])
    end

    def test_a_silent_pulse_never_wakes_a_wait_and_calls_nothing
      pulse = Pulse.silent
      @now += 1_000

      assert_nil(pulse.wake_in)
      assert_nil(pulse.beat_if_due)
    end

    def test_a_pulse_with_no_block_beats_nothing_and_does_not_raise
      pulse = Pulse.new(1, clock: -> { @now })
      @now += 2

      assert_nil(pulse.beat_if_due)
    end
  end
end
