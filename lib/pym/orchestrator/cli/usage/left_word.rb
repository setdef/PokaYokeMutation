# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class LeftWord
          def initialize(word)
            @word = word
          end

          def read(_reading)
            [@word.word]
          end
        end
      end
    end
  end
end
