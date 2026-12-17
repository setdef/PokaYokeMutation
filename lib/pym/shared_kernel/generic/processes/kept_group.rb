# frozen_string_literal: true

require_relative "process_group"
require_relative "recorded_groups"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class KeptGroup
          def initialize(
            keeper_environment,
            process = Process,
            system = ProcessGroup::SYSTEM,
            recorded = RecordedGroups.new(nil)
          )
            @process = process
            @system = system
            @recorded = recorded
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
            @recorded = @recorded.of(pid)
            @system.adopt(Integer(@keeper), pid)
          end

          def kill
            # The keeper holds the group, so its ID reaches all of it. Once the
            # group is released, the ID may be another's.
            keeper = @keeper or return

            ProcessGroup.kill(keeper, @process, @system)
            # After the group, so that no member of the group starts another
            # group while they die.
            @recorded.kill(@process, @system)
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
