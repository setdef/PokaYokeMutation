# frozen_string_literal: true

require_relative("../test_helper")
require_relative("manual_clock")
require "pym/shared_kernel/generic/processes/output_pipe"

module PokaYokeMutation
  # Stand-ins for what a watch drives, so that a test owns time: a clock that
  # moves only when the test moves it, and a process that runs until the test
  # ends it, with a pipe that only the test writes to.
  module ::WatchStandIns
    def ended_errors
      reader, writer = IO.pipe
      writer.close
      SharedKernel::Generic::Processes::OutputPipe.new(reader)
    end

    # Stands in for IO: notes how long each wait for readable pipes was asked
    # to last, and waits for none.
    class Selects
      attr_reader :timeouts

      def initialize
        @timeouts = []
      end

      def select(readers, _writers, _errors, timeout)
        @timeouts << timeout
        IO.select(readers, nil, nil, 0)
      end
    end

    # A process that runs until the test ends it, and writes only what the test
    # writes to its pipe. Ending it closes the pipe, as the end of the only
    # process that holds the pipe's write end does. Like a real process, it
    # counts as reaped only once a reap found it ended.
    class ScriptedProcess
      Done = Struct.new(:exitstatus, :termsig)
      private_constant(:Done)

      # The reader of the pipe.
      attr_reader :reader

      def initialize(exit_status = 0)
        @reader, @writer = IO.pipe
        @exit_status = exit_status
        @ended = false
        @reaped = false
        @killed = false
      end

      def write(text)
        @writer.write(text)
        nil
      end

      def finish(holding: false)
        @ended = true
        @writer.close unless holding
        nil
      end

      # The process moves its standard output and runs on, as one does that
      # reopens `$stdout`, so the pipe ends before the process does.
      def move_output
        @writer.close
        nil
      end

      def reap(_seconds = 0)
        @reaped = @ended
        nil
      end

      def reaped?
        @reaped
      end

      def running?
        reap
        !@reaped
      end

      def end_now
        @killed = running?
        @ended = true
        reap
      end

      def killed?
        @killed
      end

      def status
        Done.new(@exit_status, nil)
      end

      def kill_rest
        nil
      end

      def stop
        end_now if running?
        nil
      end

      def close
        [@reader, @writer].each { |io| io.close unless io.closed? }
      end
    end

    def after_teardown
      @scripted&.each(&:close)
      super
    end

    def scripted_process(*)
      ScriptedProcess.new(*).tap { |made| (@scripted ||= []) << made }
    end

    def clock
      @clock ||= ManualClock.new(100.0)
    end
  end
end
