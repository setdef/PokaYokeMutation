# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/nonblocking_read"
require_relative "read_deadline"

module PokaYokeMutation
  module Orchestrator
    module ProcessControl
      class ChildPipes
        class DeadlinePassed < StandardError
        end
        public_constant(:DeadlinePassed)

        def initialize(input, output)
          @input = input
          @output = output
          @buffer = String.new(encoding: Encoding::BINARY)
          @ended = false
        end

        def write(line)
          @input.puts(line)
          true
        rescue IOError, SystemCallError
          false
        end

        def read(seconds)
          deadline = ReadDeadline.new(seconds)
          deadline = fill(deadline) until @ended || @buffer.include?("\n")
          take
        end

        def close
          close_input
          @output.close
        end

        private def take
          @buffer.sub!(/\A([^\n]*?)\r\n/, "\\1\n")
          line = @buffer.slice!(/\A[^\n]*\n?/).to_s
          line.empty? ? nil : line.force_encoding(Encoding.default_external)
        end

        private def fill(deadline)
          raise(DeadlinePassed) unless @output.wait_readable(deadline.left)

          chunk = SharedKernel::Generic::Processes::NonblockingRead.call(@output)
          case chunk
          when String then heard(chunk, deadline)
          when :wait_readable then deadline
          else ended(deadline)
          end
        end

        private def heard(chunk, deadline)
          @buffer << chunk
          deadline.renewed
        end

        private def ended(deadline)
          @ended = true
          deadline
        end

        private def close_input
          # Closing flushes what a child that has ended never read, which
          # raises Errno::EPIPE on Windows.
          @input.close
        rescue Errno::EPIPE
          nil
        end
      end
    end
  end
end
