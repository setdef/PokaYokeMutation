# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/line_reader"
require_relative "../shared_kernel/protocol/run_messages/message"

module PokaYokeMutation
  module ProjectProcess
    class LinePipe
      def initialize(io, &lines)
        @reader = SharedKernel::Generic::Processes::LineReader.new(io)
        @lines = lines
        @started = false
      end

      def io
        @reader.open_io
      end

      def take(ready)
        return unless closed_on_read?(ready)

        close
        yield
        nil
      end

      def finish
        @reader.finish(&@lines)
      end

      def close
        @reader.close
      end

      def started?
        @started
      end

      def polled?
        # A line on the pipe wakes the wait that the pipe is in.
        false
      end

      private def closed_on_read?(ready)
        pipe = io
        return false unless pipe && ready.include?(pipe)

        @reader.read { |line| hand_on(line) } == :closed
      end

      private def hand_on(line)
        @started ||= SharedKernel::Protocol::RunMessages::Message.started?(line)
        @lines.call(line)
      end
    end
  end
end
