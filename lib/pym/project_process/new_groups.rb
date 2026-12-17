# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/recorded_groups"
require_relative "spawn_call"

module PokaYokeMutation
  module ProjectProcess
    class NewGroups
      SPAWNERS = [::Process.singleton_class, ::Kernel.singleton_class].freeze
      # Where spawn is private, so the project's objects don't gain a public one.
      PRIVATE_SPAWNERS = [::Kernel].freeze
      OPENERS = [::IO.singleton_class].freeze
      private_constant(:SPAWNERS, :PRIVATE_SPAWNERS, :OPENERS)

      class Spawning < Module
        def initialize(groups, visibility = :public)
          super()
          # Steep can't type a block's super with arguments.
          # steep:ignore:start
          define_method(:spawn) do |*arguments, **options|
            pid = super(*arguments, **options)
            groups.started(SpawnCall.new(arguments, options), pid)
            pid
          end
          # steep:ignore:end
          __send__(visibility, :spawn)
        end
      end

      class Opening < Module
        def initialize(groups)
          super()
          # As in Spawning.
          # steep:ignore:start
          define_method(:popen) do |*arguments, **options, &block|
            call = SpawnCall.new(arguments, options)
            next groups.opened(call, super(*arguments, **options)) unless block

            super(*arguments, **options, &groups.opening(call, block))
          end
          # steep:ignore:end
        end
      end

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
        NewGroups.hook(spawners, Spawning.new(self))
        NewGroups.hook(private_spawners, Spawning.new(self, :private))
        NewGroups.hook(openers, Opening.new(self))
        nil
      end

      def started(call, pid)
        @recorded.record(pid) if call.new_group?
        nil
      end

      def opened(call, io)
        # IO.popen("-") gives the child nil.
        started(call, io.pid) if io
        io
      end

      def opening(call, block)
        -> (io) { block.call(opened(call, io)) }
      end
    end
  end
end
