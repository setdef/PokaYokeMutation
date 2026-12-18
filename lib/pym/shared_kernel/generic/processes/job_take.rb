# frozen_string_literal: true

# First, so that the const_added hook in namespace.rb catches every constant defined after it.
require_relative "../../../namespace"
require_relative "job"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        module ProcessGroup
          class JobTake
            OTHER = "Windows opened another process for project process %<pid>d, so the processes that its " \
              "poka-yokes start could outlive its red rabbit test."
            ENDING_MILLISECONDS = 1000
            private_constant(:OTHER, :ENDING_MILLISECONDS)

            def initialize(windows, job)
              @windows = windows
              @job = job
            end

            def call(pid)
              handle = @windows.open_process(pid)
              refused("open a project process to put it in its job") if handle.zero?
              begin
                assign(handle, pid)
              ensure
                @windows.close(handle)
              end
            end

            private def assign(handle, pid)
              # Windows ignores the two lowest bits of a process ID, so the
              # handle can be another process's than the one that pid names.
              raise(Job::Refused, format(OTHER, pid:)) if @windows.process_id(handle) != pid
              return if @windows.assign_process(@job, handle).nonzero?

              error = @windows.last_error
              # Windows refuses a process that has ended, which holds nothing
              # more for the job to end, and one that has just exited before its
              # handle signals it, so the look waits. A process refused for
              # another reason isn't ending, and is refused a second later.
              refused("put a project process in its job", error) unless @windows.ended?(handle, ENDING_MILLISECONDS)
            end

            private def refused(what, error = @windows.last_error)
              JobHeld.refuse(what, error)
            end
          end
        end
      end
    end
  end
end
