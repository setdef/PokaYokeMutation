# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/child_process"
require_relative "line_pipe"

module PokaYokeMutation
  module ProjectProcess
    class WorkerProcess
      def initialize(started, commands, &)
        @child, results, @errors = started
        @pipe = LinePipe.new(results, &)
        @commands = commands
      end

      def running?
        @child.running?
      end

      def reaped?
        @child.reaped?
      end

      def open?
        [@pipe.io].any?
      end

      def give(line)
        @errors.clear
        @commands.write(line)
        nil
      rescue Errno::EPIPE
        # The worker has ended, and its reap ends the red rabbit test.
        nil
      end

      def outputs
        [@pipe.io, *@errors.outputs].compact
      end

      def take(ready)
        # What the worker writes to standard error is read as it comes, so the worker never waits
        # on a full pipe. The system can take a moment more to let an ending process be reaped.
        @errors.take(ready) { nil }
        @pipe.take(ready) { @child.reap(SharedKernel::Generic::Processes::ChildProcess::ENDING_SECONDS) }
        @child.reap
      end

      def tail
        @errors.tail
      end

      def end_now
        # What its poka-yokes started dies with it, before the pipe is read to its end.
        @child.stop
        @pipe.finish
        @child.status
      end

      def retire
        @child.stop
        @errors.finish
        close
      end

      def stop
        @child.stop
      ensure
        close
      end

      private def close
        # Each close does nothing to a pipe that is closed already.
        [@pipe, @errors, @commands].each(&:close)
        nil
      end
    end
  end
end
