# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/child_process"
require_relative "../../shared_kernel/generic/processes/ending"
require_relative "../../shared_kernel/generic/processes/output_pipe"
require_relative "worker_pipes"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class AheadProcess
        def self.opened(folder, &)
          (started, release), rings = SharedKernel::Generic::Processes::OutputPipe.opened(&)
          child, errors = started
          # The process waits for this line before it loads the project's code, and the spawn has
          # put it in its group by now.
          release.start
          new(child, WorkerPipes.new(release, errors, rings), folder)
        end

        def initialize(child, pipes, folder)
          @child = child
          @pipes = pipes
          @folder = folder
        end

        def outputs
          @pipes.outputs
        end

        def wait(ready)
          # Whether the process has ended matters only once it has a red rabbit test to run.
          @pipes.copy(ready)
        end

        def release(line)
          @pipes.release(line)
        end

        def take(ready)
          # The system can take a moment more to let an ending process be reaped.
          @pipes.take(ready) { @child.reap(SharedKernel::Generic::Processes::ChildProcess::ENDING_SECONDS) }
          @child.reap
        end

        def rung?
          @pipes.rung?
        end

        def reaped?
          @child.reaped?
        end

        def running?
          @child.running?
        end

        def open?
          @pipes.outputs.any?
        end

        def tail
          @pipes.tail
        end

        def ended(timer)
          # Timed out only if the process itself still ran at its deadline. What its poka-yokes
          # started dies with it, before the pipe is read to its end.
          timed_out = @child.running?
          @child.stop
          @pipes.finish
          SharedKernel::Generic::Processes::Ending.of(@child.status, timed_out:, duration_ms: timer.elapsed_ms)
        ensure
          stop
        end

        def stop
          @child.stop
        ensure
          @pipes.close
          @folder.remove
        end
      end
    end
  end
end
