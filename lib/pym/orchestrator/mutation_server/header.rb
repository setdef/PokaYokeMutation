# frozen_string_literal: true

require_relative "fault"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Header
        LENGTH = /(?<![\w-])content-length:(.*)\z/i
        WHOLE = /\A[0-9]+\z/
        private_constant(:LENGTH, :WHOLE)

        def initialize(text)
          @lengths = text.split("\r\n").filter_map { |line| line[LENGTH, 1]&.strip }
        end

        def length
          first, *others = @lengths
          return Fault.parse("The message has no Content-Length field.") unless first
          return Fault.parse("The message has #{others.size + 1} Content-Length fields.") if others.any?

          whole(first)
        end

        private def whole(value)
          return Integer(value, 10) if value.match?(WHOLE)

          Fault.parse(%(The Content-Length field "#{value}" isn't a whole number of bytes.))
        end
      end
    end
  end
end
