# frozen_string_literal: true

require_relative "byte_reading"
require_relative "edit"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class EditedFile
          def initialize(original, edit)
            @original = original
            @start = edit.start_offset
            @finish = edit.end_offset
            @text = edit.replacement.b
          end

          def change
            start = kept_start
            return unless start

            back = kept_back(start)
            middle = (start - @start)...(@text.bytesize - back)
            Edit.new(start, @finish - back, @original.spliced(@text, @finish, -back).byteslice(middle).to_s)
          end

          private def kept_start
            # The edited file is never built, so the time follows the edit and not
            # the file's length.
            after = @start + @text.bytesize
            held = @start + @original.holding(@text, @start)
            if held < after
              held
            elsif after != @finish
              after + @original.repeating(@finish, after)
            end
          end

          private def kept_back(start)
            # The limit keeps both reads from passing the start of their strings,
            # where getbyte counts from the end. A start past the end of the
            # replacement or of the edit makes the count negative, which puts the
            # end that the file keeps after the edit's end.
            length = @text.bytesize
            ByteReading.backward(@text, length)
              .agreeing(@original.before(@finish), [@finish, @start + length].min - start)
          end
        end
      end
    end
  end
end
