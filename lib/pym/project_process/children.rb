# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/timer"
require_relative "../shared_kernel/generic/processes/watches"
require_relative "child_watch"
require_relative "runtime"
require_relative "workers"

module PokaYokeMutation
  module ProjectProcess
    class Children
      def initialize(workers, relay)
        @workers = workers
        @relay = relay
        @watches = SharedKernel::Generic::Processes::Watches.new
        @slots = {}
      end

      def start(run, work)
        # The hits that the project's Ractors made while it loaded go into
        # the static bucket that the child inherits.
        Runtime::RECORDER.drain
        started, slot = @workers.start(work, @slots.values)
        held(run, watch(run, started), slot)
      end

      def give(run)
        # As for a child that starts, though only a worker's first red rabbit test needs it.
        Runtime::RECORDER.drain
        worker = @workers.take(@slots.values)
        worker.give(run, &relayed(run))
        held(run, worker, worker.slot)
      end

      def retire
        @workers.stop
      end

      def wait(commands)
        readable, ended = @watches.wait([commands])
        ended.each do |run, ending|
          @slots.delete(run)
          @relay.exited(run, ending)
        end
        readable
      end

      def stop
        @watches.stop
      ensure
        @slots.clear
        @workers.stop
      end

      private def held(run, watch, slot)
        @watches.add(watch)
        @slots[run] = slot
        nil
      end

      private def relayed(run)
        -> (line) { @relay.message(run, line) }
      end

      private def watch(run, started)
        child, reader, errors = started
        timer = SharedKernel::Generic::Processes::Timer.new(run.timeout_ms)
        ChildWatch.new(run, child, reader, timer, errors, &relayed(run))
      end
    end
  end
end
