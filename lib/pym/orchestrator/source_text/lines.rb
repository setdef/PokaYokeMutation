# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module SourceText
      class Lines
        NEWLINE = 10
        private_constant(:NEWLINE)

        def self.of(text)
          offset = 0
          ends = text.b.each_line.map { |line| offset += line.bytesize }
          new([0, *ends.select { |end_offset| text.getbyte(end_offset - 1) == NEWLINE }])
        end

        def initialize(starts)
          @starts = starts
        end

        def number(offset)
          @starts.bsearch_index { |start| start > offset } || @starts.size
        end

        def start(number)
          @starts[number - 1]
        end
      end
    end
  end
end
