# frozen_string_literal: true

require_relative "given_run"
require_relative "room"
require_relative "worker_process"

module PokaYokeMutation
  module ProjectProcess
    class Worker
      UNGIVEN = "The worker was given no red rabbit test."
      private_constant(:UNGIVEN)

      attr_reader :slot

      def initialize(started, commands, slot, room)
        @process = WorkerProcess.new(started, commands) { |line| given.hear(line) }
        @slot = slot
        @room = room
        @given = nil
      end

      def running?
        @process.running?
      end

      def give(run, &)
        @given = GivenRun.new(run, &)
        @room.use
        @process.give("#{run.to_json}\n")
      end

      def outputs
        @process.outputs
      end

      def wake_in
        given.wake_in(@process)
      end

      def take(ready)
        @process.take(ready)
      end

      def done?
        given.done?(@process)
      end

      def finish
        run = given
        ending = run.ended? ? ended_test(run) : ended_process(run)
        [run.run, ending.with(errors: @process.tail)]
      end

      def stop
        @process.stop
      end

      private def given
        @given or raise(ArgumentError, UNGIVEN)
      end

      private def ended_test(run)
        (@room.free? && @process.running?) ? @room.rest(self) : @process.retire
        run.ended_cleanly
      end

      private def ended_process(run)
        # Timed out only if the worker still ran at its deadline.
        timed_out = @process.running?
        status = @process.end_now
        @process.retire
        run.ended_with(status, timed_out:)
      end

      # @dynamic slot
    end
  end
end
