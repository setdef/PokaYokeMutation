# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/nonblocking_read"
require_relative "unread"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Frames
        HEAD_LIMIT = 8192
        BODY_LIMIT = 64 * 1024 * 1024
        private_constant(:HEAD_LIMIT, :BODY_LIMIT)

        def initialize(input, head_limit: HEAD_LIMIT, body_limit: BODY_LIMIT)
          @input = input
          @unread = Unread.new(head_limit, body_limit)
          @ended = false
        end

        def next
          loop do
            message = @unread.take
            return message if message
            return if @ended

            fill
          end
        end

        def pump
          until @ended
            chunk = reading { SharedKernel::Generic::Processes::NonblockingRead.call(@input) }
            break if chunk == :wait_readable

            add(chunk)
          end
        end

        def ended?
          @ended
        end

        private def fill
          add(reading { @input.readpartial(SharedKernel::Generic::Processes::NonblockingRead::CHUNK) })
        end

        private def reading
          yield
        rescue EOFError, Errno::ECONNRESET, Errno::ECONNABORTED
          # A connection that broke has ended, as one that was closed has.
          nil
        end

        private def add(chunk)
          chunk ? @unread.add(chunk) : @ended = true
        end
      end
    end
  end
end
