# frozen_string_literal: true

require_relative "read_deadline"

module PokaYokeMutation
  module Orchestrator
    module ProcessControl
      class LineQueue
        LIMIT = 64 * 1024 * 1024
        public_constant(:LIMIT)

        class Overflow < StandardError
        end
        public_constant(:Overflow)

        def initialize(input, limit = LIMIT)
          @input = input
          @limit = limit
          @waiting = String.new(encoding: Encoding::BINARY)
          @gone = false
        end

        def add(line)
          return false if @gone

          @waiting << line << "\n"
          overflow if @waiting.bytesize > @limit
          flush
        end

        def drain(deadline)
          loop do
            return false unless flush
            return true if @waiting.empty?

            left = deadline.left
            return false unless left.positive? && @input.wait_writable(left)
          end
        end

        private def flush
          @gone ? false : write
        end

        private def write
          take(@waiting.empty? ? 0 : @input.write_nonblock(@waiting, exception: false))
          true
        rescue IOError, SystemCallError
          leave
          false
        end

        private def take(taken)
          @waiting.slice!(0, taken) if taken.is_a?(Integer)
        end

        private def overflow
          leave
          raise(Overflow)
        end

        private def leave
          @waiting.clear
          @gone = true
        end
      end
    end
  end
end
