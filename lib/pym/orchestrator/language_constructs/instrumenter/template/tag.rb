# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Template
          class Tag < Data.define(:start_offset, :end_offset)
            LINE_BREAK = /[\r\n]/n
            END_OF_TAG = ";"
            private_constant(:END_OF_TAG, :LINE_BREAK)

            def self.of(range)
              start_offset = range.begin
              new(start_offset:, end_offset: start_offset + Integer(range.size))
            end

            def checked(bytes, after)
              fault = fault(bytes, after)
              raise(ArgumentError, "The Ruby of a tag at bytes #{start_offset}...#{end_offset} #{fault}.") if fault

              end_offset + 1
            end

            def copy(bytes, ruby)
              ruby[start_offset...end_offset] = bytes.byteslice(start_offset...end_offset).to_s
              ruby[end_offset] = END_OF_TAG
            end

            def comments(starts)
              # A comment in a code tag runs to the end of its line in the
              # template's Ruby, past the ; that ends the tag's Ruby, so each
              # ends with the tag's Ruby. Comment::PATTERN reads one line, so
              # a comment cut there over several lines reads as one cut at its
              # line's end.
              starts.filter_map { |start| (start...end_offset) if (start_offset...end_offset).cover?(start) }
            end

            def holds?(stretch)
              start_offset <= stretch.start_offset && stretch.end_offset <= end_offset
            end

            private def fault(bytes, after)
              return "starts before the end of the tag before it" if start_offset < after
              return "ends with the template" if end_offset >= bytes.bytesize

              "is followed by a line break" if LINE_BREAK.match?(bytes.byteslice(end_offset).to_s)
            end

            # @dynamic start_offset, end_offset
          end
        end
      end
    end
  end
end
