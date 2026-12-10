# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/nonblocking_read"

module PokaYokeMutation
  module LiveLogServer
    class RunInput
      def initialize(input)
        @input = input
        @buffer = String.new(encoding: Encoding::BINARY)
      end

      def to_io
        @input.to_io
      end

      def read
        chunk = SharedKernel::Generic::Processes::NonblockingRead.call(@input)
        return [] if chunk == :wait_readable

        chunk && lines(chunk)
      end

      private def lines(chunk)
        whole, ending, @buffer = (@buffer + chunk).rpartition("\n")
        (whole + ending).lines(chomp: true)
      end
    end
  end
end
