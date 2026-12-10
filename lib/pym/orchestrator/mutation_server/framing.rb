# frozen_string_literal: true

require_relative "cut"
require_relative "fault"
require_relative "header"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Framing
        SEPARATOR = "\r\n\r\n".b
        private_constant(:SEPARATOR)

        def initialize(head_limit, body_limit)
          @head_limit = head_limit
          @body_limit = body_limit
        end

        def cut(bytes)
          stop = bytes.index(SEPARATOR)
          stop ? framed(bytes, stop) : overlong(bytes)
        end

        private def overlong(bytes)
          size = bytes.bytesize
          return if size <= @head_limit

          # The end of the header is nowhere in sight, so the bytes so far are
          # dropped, and the next header is looked for in what comes after them.
          Cut.new(dropped: size, message: long_head)
        end

        private def framed(bytes, stop)
          start = stop + SEPARATOR.bytesize
          length = Header.new(bytes.byteslice(0, stop).to_s).length
          return Cut.new(dropped: start, message: length) if length.is_a?(Fault)

          skipped(start, length, stop) || Cut.body(bytes, start, length)
        end

        private def skipped(start, length, head_size)
          fault = refusal(head_size, length)
          # The body is dropped as it comes, so that no client makes the server
          # hold more than the limit.
          fault && Cut.new(dropped: start + length, message: fault)
        end

        private def refusal(head_size, length)
          return long_body(length) if length > @body_limit

          long_head if head_size > @head_limit
        end

        private def long_head
          Fault.parse("The message's header is longer than #{@head_limit} bytes.")
        end

        private def long_body(length)
          Fault.parse("The message's body is #{length} bytes, more than the #{@body_limit} that it reads.")
        end
      end
    end
  end
end
