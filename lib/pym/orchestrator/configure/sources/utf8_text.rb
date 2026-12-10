# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        class Utf8Text
          def initialize(text)
            @text = text
          end

          def problem
            return if @text.valid_encoding?

            line = @text.lines.take_while(&:valid_encoding?).size + 1
            "it holds bytes that aren't valid UTF-8, the first on line #{line}. Save the file as UTF-8."
          end
        end
      end
    end
  end
end
