# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/recorded_groups"
require_relative "new_groups/opening"
require_relative "new_groups/spawning"
require_relative "spawn_call"

module PokaYokeMutation
  module ProjectProcess
    class NewGroups
      SPAWNERS = [::Process.singleton_class, ::Kernel.singleton_class].freeze
      PRIVATE_SPAWNERS = [::Kernel].freeze
      OPENERS = [::IO.singleton_class].freeze
      private_constant(:SPAWNERS, :PRIVATE_SPAWNERS, :OPENERS)

      def self.hook(targets, hooking)
        targets.each { |target| target.prepend(hooking) }
      end

      def initialize(recorded)
        @recorded = recorded
      end

      def install(spawners = SPAWNERS, openers = OPENERS, private_spawners = PRIVATE_SPAWNERS)
        # A process given nowhere to record, as a test's stand-in, records
        # nothing.
        return unless @recorded.recording?

        @recorded.open
        hooked(spawners, openers, private_spawners)
      end

      def started(call, pid)
        @recorded.record(pid) if call.new_group?
        nil
      end

      def opened(call, io)
        # IO.popen("-") gives the child nil.
        pid = io&.pid
        started(call, pid) if pid
        io
      end

      def opening(call, block)
        -> (io) { block.call(opened(call, io)) }
      end

      private def hooked(spawners, openers, private_spawners)
        NewGroups.hook(spawners, Spawning.new(self))
        NewGroups.hook(private_spawners, Spawning.new(self, :private))
        NewGroups.hook(openers, Opening.new(self))
        nil
      end
    end
  end
end
