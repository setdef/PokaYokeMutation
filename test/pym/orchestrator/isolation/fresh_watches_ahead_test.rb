# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/isolation/fresh_watches"

module PokaYokeMutation
  # How the set runs runs whose processes start ahead of them: up to the window
  # of processes wait for their runs while up to the window of runs run, and
  # the set releases the oldest waiting run whenever fewer than the window run.
  # Stand-ins stand for the runs and for `IO.select`.
  class FreshWatchesAheadTest < Minitest::Test
    parallelize_me!

    # A run whose process started ahead of it, and that is done once the set
    # has released it. It notes each release and finish in +events+.
    class Watch
      attr_reader :wake_in, :slot

      def initialize(name, events, output: nil, wake_in: nil)
        @name = name
        @events = events
        @output = output
        @wake_in = wake_in
        @ahead = true
      end

      def outputs
        [@output].compact
      end

      def take(_ready)
        nil
      end

      def ahead?
        @ahead
      end

      def done?
        !@ahead
      end

      def release
        @ahead = false
        @events << "released:#{@name}"
      end

      def finish
        @events << "finished:#{@name}"
        nil
      end
    end
    private_constant(:Watch)

    # `IO`'s select, which returns at once with nothing ready, and notes the
    # pipes and the timeout of each wait.
    class Select
      attr_reader :waits

      def initialize
        @waits = []
      end

      def select(readers, _writers, _errors, timeout)
        @waits << [readers, timeout]
        nil
      end
    end
    private_constant(:Select)

    # What happens to five runs whose processes start ahead, with a window of
    # two runs and two processes ahead, in order.
    FIVE_RUNS = %w[
      started:one
      started:two
      started:three
      started:four
      released:one
      released:two
      finished:one
      finished:two
      started:five
      released:three
      released:four
      finished:three
      finished:four
      released:five
      finished:five
    ].freeze
    private_constant(:FIVE_RUNS)

    def test_runs_start_ahead_up_to_the_window_and_the_oldest_is_released_while_fewer_than_the_window_run
      set = Orchestrator::Isolation::FreshWatches.new(Select.new)
      events = []
      set.run(%w[one two three four five], 2, 2) do |name|
        events << "started:#{name}"
        set.add(Watch.new(name, events))
      end

      assert_equal(FIVE_RUNS, events)
    end

    def test_the_wait_is_for_the_pipes_of_runs_started_ahead_too_and_for_no_look_of_theirs
      pipe = IO.pipe.first
      io = Select.new
      set = Orchestrator::Isolation::FreshWatches.new(io)
      set.add(Watch.new("waiting", [], output: pipe))
      running = Watch.new("running", [], wake_in: 1.0).tap(&:release)
      set.add(running)
      set.finish

      assert_equal([[[pipe], 1.0]], io.waits)
    ensure
      pipe&.close
    end
  end
end
