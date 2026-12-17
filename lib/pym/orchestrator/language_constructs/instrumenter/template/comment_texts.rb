# frozen_string_literal: true

require_relative "../../error_simulator/permits/comment_text"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Template
          class CommentTexts
            LINE_FEED = "\n"
            private_constant(:LINE_FEED)

            def initialize(text)
              @text = text
              @bytes = text.b
            end

            def at(ranges)
              ranges.sort_by(&:begin).map do |range|
                ErrorSimulator::Permits::CommentText.read(slice(range), line_of(range.begin))
              end
            end

            private def slice(range)
              @bytes.byteslice(range).to_s.force_encoding(@text.encoding)
            end

            private def line_of(offset)
              @bytes.byteslice(0, offset).to_s.count(LINE_FEED) + 1
            end
          end
        end
      end
    end
  end
end
