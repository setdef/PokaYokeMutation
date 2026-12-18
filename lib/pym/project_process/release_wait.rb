# frozen_string_literal: true

require_relative "../shared_kernel/protocol/run_messages/error"

module PokaYokeMutation
  module ProjectProcess
    class ReleaseWait
      UNSTARTED = "pym ended this process's standard input before it let the process start."
      UNRELEASED = "pym ended this process's standard input before it released the process to run its red rabbit test."
      private_constant(:UNSTARTED, :UNRELEASED)

      def self.taken(input)
        # The pipe leaves standard input before the project loads, so no code
        # of the project's reads the line that releases the red rabbit test.
        new(input.dup.tap { input.reopen(File::NULL) })
      end

      def self.started(input)
        wait = taken(input)
        begin
          wait.start
        ensure
          wait.close
        end
      end

      def initialize(io)
        @io = io
      end

      def start
        line(UNSTARTED)
      end

      def await
        line(UNRELEASED)
      end

      def gets
        @io.gets
      end

      def close
        @io.close
        nil
      end

      private def line(missing)
        @io.gets or raise(SharedKernel::Protocol::RunMessages::Error, missing)
        nil
      end
    end
  end
end
