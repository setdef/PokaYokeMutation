# frozen_string_literal: true

require_relative "../shared_kernel/protocol/run_messages/error"

module PokaYokeMutation
  module ProjectProcess
    class ReleaseWait
      UNRELEASED = "pym ended this process's standard input before it released the process to run its red rabbit test."
      private_constant(:UNRELEASED)

      def self.taken(input)
        # The pipe leaves standard input before the project loads, so no code
        # of the project's reads the line that releases the red rabbit test.
        new(input.dup.tap { input.reopen(File::NULL) })
      end

      def initialize(io)
        @io = io
      end

      def await
        @io.gets or raise(SharedKernel::Protocol::RunMessages::Error, UNRELEASED)
        nil
      ensure
        @io.close
      end
    end
  end
end
