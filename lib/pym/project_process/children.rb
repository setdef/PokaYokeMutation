# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/timer"
require_relative "../shared_kernel/generic/processes/watches"
require_relative "../shared_kernel/protocol/run_messages/slot"
require_relative "child_watch"
require_relative "runtime"
require_relative "slotted_work"

module PokaYokeMutation
  module ProjectProcess
    class Children
      def initialize(forking, relay)
        @forking = forking
        @relay = relay
        @watches = SharedKernel::Generic::Processes::Watches.new
        @slots = {}
      end

      def start(run, work)
        # The hits that the project's Ractors made while it loaded go into
        # the static bucket that the child inherits.
        Runtime::RECORDER.drain
        slot = SharedKernel::Protocol::RunMessages::Slot.lowest_free(@slots.values)
        @watches.add(watch(run, @forking.start(SlottedWork.new(work, slot))))
        @slots[run] = slot
        nil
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
      end

      private def watch(run, started)
        child, reader, errors = started
        timer = SharedKernel::Generic::Processes::Timer.new(run.timeout_ms)
        ChildWatch.new(run, child, reader, timer, errors) { |line| @relay.message(run, line) }
      end
    end
  end
end
