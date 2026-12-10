# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/isolation/fresh_watches"

module PokaYokeMutation
  # Which slot each run takes as the set starts it: the lowest that no run in
  # the set holds, so the slot of a run that finished goes to the next run that
  # starts. Stand-ins stand for the runs and for `IO.select`.
  class FreshWatchesSlotsTest < Minitest::Test
    parallelize_me!

    # A run in +slot+ that is done after the first wait, and notes its finish
    # in +finished+.
    class Watch
      attr_reader :slot

      def initialize(slot, finished)
        @slot = slot
        @finished = finished
        @done = false
      end

      def outputs
        []
      end

      def wake_in
        1.0
      end

      def take(_ready)
        @done = true
      end

      def done?
        @done
      end

      def ahead?
        false
      end

      def finish
        @finished << @slot
        nil
      end
    end
    private_constant(:Watch)

    # `IO`'s select, which returns at once with nothing ready.
    class Select
      def select(*)
        nil
      end
    end
    private_constant(:Select)

    def test_each_run_that_starts_takes_the_lowest_slot_that_no_run_in_the_set_holds
      set = Orchestrator::Isolation::FreshWatches.new(Select.new)
      finished = []
      set.add(Watch.new(0, finished))
      slots = []
      set.run(%i[one two three], 3) do |_run, slot|
        slots << slot
        set.add(Watch.new(slot, finished))
      end

      assert_equal([[1, 2, 0], [0, 1, 2, 0]], [slots, finished])
    end
  end
end
