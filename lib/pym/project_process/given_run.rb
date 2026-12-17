# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/ending"
require_relative "../shared_kernel/generic/processes/timer"
require_relative "../shared_kernel/protocol/run_messages/message"

module PokaYokeMutation
  module ProjectProcess
    class GivenRun
      attr_reader :run

      def initialize(run, &lines)
        @run = run
        @lines = lines
        @timer = SharedKernel::Generic::Processes::Timer.new(run.timeout_ms)
        @ended = false
      end

      def hear(line)
        message = SharedKernel::Protocol::RunMessages::Message
        timer = @timer
        timer.poka_yokes_started if !timer.poka_yokes_started? && message.started?(line)
        @ended ||= message.ended?(line)
        @lines.call(line)
      end

      def ended?
        @ended
      end

      def done?(process)
        @ended || process.reaped? || @timer.over?
      end

      def wake_in(process)
        # A worker whose pipe ended without its ending can end at any moment after.
        left = @timer.left
        process.open? ? left : [left, SharedKernel::Generic::Processes::Timer::POLL_SECONDS].min
      end

      def ended_cleanly
        # The worker said that the red rabbit test ended, so the test ended as a process of its
        # own ends when it exits with 0, whatever the worker does after it.
        SharedKernel::Generic::Processes::Ending.new(
          exit_status: 0, signal: nil, timed_out: false, duration_ms: @timer.elapsed_ms, errors: ""
        )
      end

      def ended_with(status, timed_out:)
        SharedKernel::Generic::Processes::Ending.of(status, timed_out:, duration_ms: @timer.elapsed_ms)
      end

      # @dynamic run
    end
  end
end
