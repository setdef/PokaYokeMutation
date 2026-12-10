# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        module Job
          class Refused < StandardError
          end

          module Unneeded
            def self.for_this_process
              self
            end

            def self.join
              nil
            end
          end

          class KillOnClose
            def self.for_this_process
              # Only Windows needs the job, so only it loads Fiddle.
              require_relative("job_objects")
              new(JobObjects.new)
            end

            def initialize(windows)
              @windows = windows
              @handle = nil
            end

            def join
              # Windows ends every process in the job once its last handle
              # closes, this process included, so the handle stays open for as
              # long as this process lives, and a second join keeps the job of
              # the first.
              @handle ||= joined
              nil
            end

            private def joined
              job = @windows.create_job
              refused("make a job") if job.zero?
              refused("make the job end its processes when it closes") if @windows.kill_on_close(job).zero?
              refused("put this process in the job") if @windows.assign_this_process(job).zero?
              job
            end

            private def refused(what)
              raise(
                Refused,
                "Windows refused to #{what} (error #{@windows.last_error}), " \
                  "so the processes of the verification could outlive pym."
              )
            end
          end

          SYSTEM = { true => Unneeded, false => KillOnClose }[Process.respond_to?(:setpgid)].for_this_process
          public_constant(:Refused, :Unneeded, :KillOnClose, :SYSTEM)
        end
      end
    end
  end
end
