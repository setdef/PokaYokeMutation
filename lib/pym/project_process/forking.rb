# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/child_process"
require_relative "../shared_kernel/generic/processes/host"
require_relative "../shared_kernel/generic/processes/output_pipe"
require_relative "../shared_kernel/protocol/child_environment"
require_relative "child_start"
require_relative "forked_child"

module PokaYokeMutation
  module ProjectProcess
    class Forking
      def initialize(
        streams,
        host = SharedKernel::Generic::Processes::Host.running,
        recorded: SharedKernel::Generic::Processes::RecordedGroups.new(nil)
      )
        @host = host
        @recorded = recorded
        @child = ForkedChild.new(streams, host.process, recorded)
      end

      def start(work)
        reader, writer = IO.pipe
        child, errors = forked(work, writer)
        writer.close
        [child, reader, errors]
      end

      private def forked(work, writer)
        SharedKernel::Generic::Processes::OutputPipe.opened { |errors| started(work, writer, errors) }
      end

      private def started(work, writer, errors)
        keeper_environment = SharedKernel::Protocol::ChildEnvironment.with
        SharedKernel::Generic::Processes::ChildProcess.started(keeper_environment, @host, recorded: @recorded) do |kept|
          forked_into(ChildStart.new(work:, writer:, errors:, group: Integer(kept.id)))
        end
      end

      private def forked_into(start)
        child = @child
        grouped(@host.process.fork { child.call(start) }, start.group)
      end

      private def grouped(pid, group)
        # A KILL of the group sent before the child has run its own setpgid
        # misses the child, which then outlives its time limit.
        @host.process.setpgid(pid, group)
        pid
      rescue Errno::ESRCH, Errno::EACCES, Errno::EPERM
        # The child has ended already, and nothing is left to put in a group.
        pid
      end
    end
  end
end
