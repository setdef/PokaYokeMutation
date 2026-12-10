# frozen_string_literal: true

require_relative "../../shared_kernel/verification/location"
require_relative "../../shared_kernel/verification/position"
require_relative "lines"

module PokaYokeMutation
  module Orchestrator
    module SourceText
      class Text
        def initialize(text)
          @text = text
          @lines = Lines.of(text)
        end

        def location(start_offset, end_offset)
          check(start_offset, end_offset)
          SharedKernel::Verification::Location.new(position(start_offset), position(end_offset))
        end

        private def check(start_offset, end_offset)
          bad = [start_offset, end_offset].find { |offset| !boundary?(offset) }
          refuse("byte offset #{bad} is not on a character boundary") if bad
          refuse("start offset #{start_offset} is after end offset #{end_offset}") if start_offset > end_offset
        end

        private def boundary?(offset)
          # String#byteindex raises IndexError for an offset that is not on a
          # character boundary, and returns nil for one past the end of the text,
          # which is the check Ruby offers for both. A negative offset counts from
          # the end of the text there, so it needs a check of its own.
          !offset.negative? && @text.byteindex("", offset)
        rescue IndexError
          false
        end

        private def refuse(message)
          raise(ArgumentError, "#{message}, in a text of #{@text.bytesize} bytes")
        end

        private def position(offset)
          line = @lines.number(offset)
          SharedKernel::Verification::Position.new(line, code_units(@lines.start(line), offset) + 1)
        end

        private def code_units(line_start, offset)
          # The report places a replacement by JavaScript string index, which
          # counts UTF-16 code units.
          bytes = @text.byteslice(line_start, offset - line_start).to_s
          bytes.encode(Encoding::UTF_16LE, invalid: :replace, undef: :replace).bytesize / 2
        end
      end
    end
  end
end
