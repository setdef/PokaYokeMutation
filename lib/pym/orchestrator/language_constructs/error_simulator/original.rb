# frozen_string_literal: true

require_relative "byte_reading"
require_relative "edited_file"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Original
          def initialize(source)
            @bytes = source.b
          end

          def change(edit)
            EditedFile.new(self, edit).change
          end

          def holding(text, offset)
            ByteReading.forward(text, 0).agreeing(from(offset), text.bytesize)
          end

          def before(offset)
            ByteReading.backward(@bytes, offset)
          end

          def repeating(offset, other)
            from(offset).agreeing(from(other), @bytes.bytesize)
          end

          def spliced(text, offset, length)
            "#{text}#{@bytes.byteslice(offset, length)}"
          end

          private def from(offset)
            ByteReading.forward(@bytes, offset)
          end
        end
      end
    end
  end
end
