# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/isolation/fresh_watches"

module PokaYokeMutation
  # How the set hands the next run to a worker whose red rabbit test ended with
  # room for another, and ends a worker that has nothing left to take. Stand-ins
  # stand for the runs, the workers, and `IO.select`.
  class FreshWatchesWorkersTest < Minitest::Test
    parallelize_me!

    # A worker that notes whether it was stopped.
    class Worker
      attr_reader :slot

      def initialize(slot)
        @slot = slot
        @stopped = false
      end

      def stop
        @stopped = true
        nil
      end

      def stopped?
        @stopped
      end
    end
    private_constant(:Worker)

    # A run that is done at once, and leaves its worker, if any.
    class Watch
      attr_reader :slot

      def initialize(slot, worker)
        @slot = slot
        @worker = worker
      end

      def outputs
        []
      end

      def take(_ready)
        nil
      end

      def wake_in
        0
      end

      def ahead?
        false
      end

      def done?
        true
      end

      def finish
        @worker
      end
    end
    private_constant(:Watch)

    # `IO`'s select, which returns at once with nothing ready.
    module Select
      def self.select(*)
        nil
      end
    end
    private_constant(:Select)

    def ran(runs, workers)
      set = Orchestrator::Isolation::FreshWatches.new(Select)
      handed = []
      set.run(runs, 1) do |run, slot, worker|
        handed << [run, slot, worker]
        set.add(Watch.new(slot, workers[run]))
      end
      handed
    end

    def test_a_worker_with_room_takes_the_next_run_in_its_slot
      worker = Worker.new(3)
      handed = ran(%i[one two three], one: worker)

      assert_equal([[:one, 0, nil], [:two, 3, worker], [:three, 0, nil]], handed)
    end

    def test_a_worker_with_nothing_left_to_take_ends
      worker = Worker.new(0)
      ran(%i[one], one: worker)

      assert_predicate(worker, :stopped?)
    end

    def test_a_worker_whose_next_run_raises_ends_and_so_does_every_other_waiting_worker
      workers = [Worker.new(1), Worker.new(2)]
      set = Orchestrator::Isolation::FreshWatches.new(Select)
      workers.each { |worker| set.add(Watch.new(worker.slot, worker)) }
      assert_raises(StopIteration) { set.run(%w[one], 2) { |_run, _slot, worker| raise(StopIteration) if worker } }

      assert_equal([true, true], workers.map(&:stopped?))
    end
  end
end
