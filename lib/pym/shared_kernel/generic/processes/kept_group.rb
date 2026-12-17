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
            @system.spawn_options(Integer(@keeper))
          end

          def starting
            yield
          rescue
            # A start that failed leaves the keeper alone in its group.
            kill_rest
            raise
          end

          def adopt(pid)
            @system.adopt(Integer(@keeper), pid)
          end

          def kill
            # The keeper holds the group, so its ID reaches all of it. Once the
            # group is released, the ID may be another's.
            keeper = @keeper or return

            ProcessGroup.kill(keeper, @process, @system)
          end

          def kill_rest
            kill
            release
          end

          def release
            keeper = @keeper or return
            @keeper = nil
            @system.release(keeper, @process)
          end
        end
      end
    end
  end
end
