# frozen_string_literal: true

require_relative "../../shared_kernel/generic/cleanup_steps"
require_relative "../../shared_kernel/generic/processes/child_process"
require_relative "../../shared_kernel/generic/processes/nonblocking_read"
require_relative "../../shared_kernel/generic/processes/timer"
require_relative "../process_control/deferred"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class ParentEnd
        def initialize(child, pipes, grace)
          @child = child
          @pipes = pipes
          @grace = grace
        end

        def bring_about
          # Once its standard input closes, the parent ends every child it
          # still runs, and then itself.
          SharedKernel::Generic::CleanupSteps.run(
            -> { @pipes.commands.close }, -> { given_grace }, -> { @pipes.results.close }
          )
        end

        private def given_grace
          # The one long wait of a stop, so a signal ends it at once even while the caller defers
          # signals for the rest of the stop.
          ProcessControl::Deferred.lifted { wait_out_grace }
        ensure
          # Killed with its group if it still runs after its grace, or if a signal cut the grace
          # short. Either way, what the project's code started in the group while it loaded dies
          # with it.
          @child.stop
        end

        private def wait_out_grace
          # The results pipe ends once the parent and every child it forked have ended. Their lines
          # in the meantime belong to no flight, and a parent that writes without pause still gets only
          # its grace.
          timer = SharedKernel::Generic::Processes::Timer.new(0, @grace)
          results = @pipes.results
          nil while results.wait_readable(timer.left) && !timer.over? && SharedKernel::Generic::Processes::NonblockingRead.call(results)
          @child.reap(SharedKernel::Generic::Processes::ChildProcess::ENDING_SECONDS)
        end
      end
    end
  end
end
