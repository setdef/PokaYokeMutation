# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class ParentOnly < Module
          def self.keep(pipe, process = Process)
            # Spawn hands the descriptor over without close-on-exec, so every
            # program that the project's code runs would hold the pipe, and the
            # orchestrator, which learns that the parent ended from the pipe's
            # end, would wait for that program too.
            pipe.close_on_exec = true
            # A process that the project's code forks, and that runs no program,
            # would hold it the same way. Ruby documents Process._fork as the
            # place to hook every fork that Ruby makes, the parent's own forks
            # of each child among them.
            process.singleton_class.prepend(new(pipe))
            pipe
          end

          def self.leave(pipe)
            # A child's own child inherits the pipe closed.
            return if pipe.closed?

            # Close leaves the descriptor open while autoclose is off, as it is
            # for an IO made from a descriptor number.
            pipe.autoclose = true
            pipe.close
          end

          def initialize(pipe)
            super()
            define_method(:_fork) do
              # @type var pid: Integer
              pid = _ = super()
              ParentOnly.leave(pipe) if pid.zero?
              pid
            end
          end
        end
      end
    end
  end
end
