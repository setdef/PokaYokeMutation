# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class Adoption
          def initialize(child, group, process = Process)
            @child = child
            @group = group
            @process = process
          end

          def call
            @group.adopt(@child.pid)
            @child
          rescue
            ending
            raise
          end

          private def ending
            # By the process's own ID, since its group doesn't hold it, and
            # reaped before the ID can pass to another process.
            @process.kill(:KILL, @child.pid)
            nil
          rescue SystemCallError
            # The process has ended already.
            nil
          ensure
            @child.status
            @group.kill_rest
          end
        end
      end
    end
  end
end
