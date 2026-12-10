# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/watch"
require_relative "line_pipe"

module PokaYokeMutation
  module ProjectProcess
    class ChildWatch
      attr_reader :subject

      def initialize(subject, child, output, timer, errors, &)
        @subject = subject
        @errors = errors
        # The child writes the start of its first poka-yoke on the pipe, as a
        # line.
        pipe = LinePipe.new(output, &)
        @watch = SharedKernel::Generic::Processes::Watch.new(child, pipe, timer, pipe)
      end

      def outputs
        [*@watch.outputs, *@errors.outputs]
      end

      def wake_in
        @watch.wake_in
      end

      def take(ready)
        # What the child writes to standard error is read as it comes, so the
        # child never waits on a full pipe and the parent keeps only its end.
        @errors.take(ready) { nil }
        @watch.take(ready)
      end

      def done?
        @watch.done?
      end

      def finish
        # The watch ends what the child's poka-yokes started first, so the pipe
        # holds all that the child wrote.
        ending = @watch.finish
        @errors.finish
        [@subject, ending.with(errors: @errors.tail)]
      end

      def stop
        @watch.stop
      ensure
        @errors.close
      end

      # @dynamic subject
    end
  end
end
