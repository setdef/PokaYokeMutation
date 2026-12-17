# frozen_string_literal: true

# First, so that the const_added hook in namespace.rb catches every constant defined after it.
require_relative "../../../namespace"
require_relative "job"
require_relative "job_take"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        module ProcessGroup
          class JobHeld
            WINDOWS = lambda do
              # Only Windows makes these jobs, so only it loads Fiddle, and
              # only the orchestrator, which starts the project processes.
              require_relative("job_objects")
              JobObjects.new
            end
            OUTLIVE = "so the processes that its poka-yokes start could outlive its red rabbit test."
            REFUSED = "Windows refused to %<what>s (error %<error>d), #{OUTLIVE}".freeze
            private_constant(:WINDOWS, :OUTLIVE, :REFUSED)

            def self.refuse(what, error)
              raise(Job::Refused, format(REFUSED, what:, error:))
            end

            def initialize(windows = WINDOWS)
              @windows = windows
            end

            def spawn_options(_job)
              # A group of its own is how Windows keeps a console's Ctrl-C from
              # reaching the process, so it never raises Interrupt in the
              # project's code with a red rabbit active. The orchestrator ends the
              # process itself.
              { new_pgroup: true }
            end

            def keep(_environment, _process)
              job = windows.create_job
              refused("make a job for a project process") if job.zero?
              limited(job)
            end

            def adopt(job, pid)
              JobTake.new(windows, job).call(pid)
            end

            def kill(job, _process)
              # Windows puts every process that a process in the job starts in
              # the job, whatever group it asks for, so this ends them all.
              windows.terminate(job)
              nil
            end

            def kill_group(_group, _process)
              # Windows has no process groups, and the job ends every process
              # that the job's process started.
              nil
            end

            def release(job, _process)
              windows.close(job)
              nil
            end

            private def windows
              @windows.call
            end

            private def limited(job)
              return job if windows.kill_on_close(job).nonzero?

              error = windows.last_error
              windows.close(job)
              refused("make the job of a project process end what it holds when it closes", error)
            end

            private def refused(what, error = windows.last_error)
              JobHeld.refuse(what, error)
            end
          end
        end
      end
    end
  end
end
