# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class GivenValue
          def initialize(role, word)
            @role = role
            @word = word
          end

          def read(reading)
            reading.set("--#{@role.flag.name}", @role.attached ? @word.value : @word.word)
            []
          end
        end
      end
    end
  end
end
