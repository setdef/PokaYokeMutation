# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        class TextPlace
          def initialize(text, offset)
            @before = text.byteslice(0, offset).to_s
          end

          def to_s
            "at line #{@before.count("\n") + 1}, column #{@before.split("\n", -1).last.to_s.length + 1}"
          end
        end
      end
    end
  end
end
