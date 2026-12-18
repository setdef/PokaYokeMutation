# frozen_string_literal: true

require_relative "../shared_kernel/generic/cleanup_steps"
require_relative "../shared_kernel/generic/processes/room"
require_relative "../shared_kernel/protocol/run_messages/slot"
require_relative "command_pipe"
require_relative "slotted_work"
require_relative "worker"

module PokaYokeMutation
  module ProjectProcess
    class Workers
      def initialize(forking, limit, &loop)
        @forking = forking
        @limit = limit
        @loop = loop
        @idle = []
      end

      def take(taken)
        ended, @idle = @idle.partition { |worker| !worker.running? }
        # A worker can end while it waits, as when a thread that an earlier red rabbit test started
        # ends the process.
        SharedKernel::Generic::CleanupSteps.stop_all(ended)
        @idle.shift || forked(free(taken))
      end

      def start(work, taken)
        slot = free(taken)
        [forked_child(work, slot), slot]
      end

      def slots
        @idle.map(&:slot)
      end

      def stop
        SharedKernel::Generic::CleanupSteps.stop_all(@idle)
      end

      private def free(taken)
        SharedKernel::Protocol::RunMessages::Slot.lowest_free(taken + slots)
      end

      private def forked_child(work, slot)
        @forking.start(SlottedWork.new(work, slot))
      end

      private def forked(slot)
        started, commands = CommandPipe.opened { |reader| forked_child(@loop.call(reader), slot) }
        # @type var room: SharedKernel::Generic::Processes::Room[Worker]
        room = SharedKernel::Generic::Processes::Room.new(@limit) { |worker| @idle << worker }
        Worker.new(started, commands, slot, room)
      end
    end
  end
end
