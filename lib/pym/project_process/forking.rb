# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/child_process"
require_relative "../shared_kernel/generic/processes/output_pipe"
require_relative "../shared_kernel/protocol/child_environment"
require_relative "child_start"
require_relative "finisher"
require_relative "group_join"
require_relative "run_report"

module PokaYokeMutation
  module ProjectProcess
    class Forking
      def initialize(streams, process = Process, system = SharedKernel::Generic::Processes::ProcessGroup::SYSTEM)
        @streams = streams
        @process = process
        @system = system
        @finisher = Finisher.new(process)
      end

      def start(work)
        reader, writer = IO.pipe
        child, errors = forked(work, writer)
        writer.close
        [child, reader, errors]
      end

      def child(start)
        report = RunReport.new(start.writer)
        # Inside the finisher, so that a raise in the setup is the work's
        # error, as one in the work is, and ends the child with exit!. The
        # child's pipe is open from the fork, so the error can be written.
        @finisher.call(report) do
          settle(start)
          start.work.call(report)
        end
      end

      private def settle(start)
        ProjectProcess::GroupJoin.new(@process).call(start.group)
        @streams.call(start.errors)
      end

      private def forked(work, writer)
        SharedKernel::Generic::Processes::OutputPipe.opened { |errors| started(work, writer, errors) }
      end

      private def started(work, writer, errors)
        keeper_environment = SharedKernel::Protocol::ChildEnvironment.with
        SharedKernel::Generic::Processes::ChildProcess.started(keeper_environment, @process, @system) do |kept|
          forked_into(ChildStart.new(work:, writer:, errors:, group: Integer(kept.id)))
        end
      end

      private def forked_into(start)
        grouped(@process.fork { child(start) }, start.group)
      end

      private def grouped(pid, group)
        # A KILL of the group sent before the child has run its own setpgid
        # misses the child, which then outlives its time limit.
        @process.setpgid(pid, group)
        pid
      rescue Errno::ESRCH, Errno::EACCES, Errno::EPERM
        # The child has ended already, and nothing is left to put in a group.
        pid
      end
    end
  end
end
