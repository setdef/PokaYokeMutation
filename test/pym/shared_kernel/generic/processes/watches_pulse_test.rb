# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")
require_relative("../../../../support/watch_stand_ins")
require "pym/project_process/child_watch"
require "pym/shared_kernel/generic/processes/pulse"
require "pym/shared_kernel/generic/processes/watches"

module PokaYokeMutation
  # How a pulse ends the wait of one thread on many processes. Time is the
  # test's own, and no pipe is ever ready, so no test waits on the wall clock.
  class WatchesPulseTest < Minitest::Test
    include IsolationStandIns
    include WatchStandIns

    parallelize_me!

    # `IO`'s select, where nothing is ever ready, that records each timeout.
    class Timeouts
      attr_reader :given

      def initialize
        @given = []
      end

      def select(_readers, _writers, _errors, timeout)
        @given << timeout
        nil
      end
    end
    private_constant(:Timeouts)

    # The seconds that a process has to start, since no poka-yoke has started.
    START = SharedKernel::Generic::Processes::Timer::START_SECONDS
    private_constant(:START)

    def waiting(seconds)
      @beats = []
      @io = Timeouts.new
      pulse = SharedKernel::Generic::Processes::Pulse.new(seconds, clock:) { @beats << clock.call }
      SharedKernel::Generic::Processes::Watches.new(@io, pulse).tap do |set|
        timer = SharedKernel::Generic::Processes::Timer.new(30_000, clock:)
        made = scripted_process
        set.add(ProjectProcess::ChildWatch.new(:slow, made, made.reader, timer, ended_errors) { nil })
      end
    end

    def test_a_wait_ends_when_the_pulse_is_due_if_that_is_before_a_watch_needs_a_look
      waiting(10).wait([])

      assert_equal([10.0], @io.given)
    end

    def test_a_wait_ends_when_a_watch_needs_a_look_if_that_is_before_the_pulse_is_due
      waiting(START + 100).wait([])

      assert_equal([Float(START)], @io.given)
    end

    def test_a_wait_that_ends_when_the_pulse_is_due_calls_it
      set = waiting(10)
      clock.advance(10)
      set.wait([])

      assert_equal([clock.call], @beats)
    end

    def test_a_wait_that_ends_before_the_pulse_is_due_does_not_call_it
      set = waiting(10)
      clock.advance(9)
      set.wait([])

      assert_empty(@beats)
    end

    def test_a_pulse_alone_gives_no_reason_to_wait_when_there_is_nothing_to_wait_for
      io = Timeouts.new
      pulse = SharedKernel::Generic::Processes::Pulse.new(10, clock:)
      SharedKernel::Generic::Processes::Watches.new(io, pulse).wait([])

      assert_empty(io.given)
    end
  end
end
