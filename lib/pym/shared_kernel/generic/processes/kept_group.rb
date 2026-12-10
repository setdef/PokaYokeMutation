# frozen_string_literal: true

require_relative "process_group"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class KeptGroup
          def initialize(keeper_environment, process = Process, system = ProcessGroup::SYSTEM)
            @process = process
            @system = system
            @keeper = system.keep(keeper_environment, process)
          end

          def id
            @keeper
          end

          def spawn_options
            # Without a keeper, the system has no groups to join, and the
            # process starts in a group of its own.
            @system.spawn_options(@keeper || true)
          end

          def kill(pid)
            # The keeper leads the group, so its ID reaches the whole group.
            # Without a keeper the system has no groups, and the kill reaches the
            # process alone.
            ProcessGroup.kill(@keeper || pid, @process, @system)
          end

          def kill_rest
            # Only while the keeper keeps another group from taking the ID.
            keeper = @keeper or return

            kill(keeper)
            release
          end

          def release
            keeper = @keeper or return
            @keeper = nil
            # The keeper has ended, or the kill of its group has just ended it.
            @process.wait2(keeper)
            nil
          rescue Errno::ECHILD
            # Something else reaped it, such as the project's code in the parent
            # that forks.
            nil
          end
        end
      end
    end
  end
end
