# frozen_string_literal: true

require_relative("../mistake")
require_relative("complaint")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class NamedFlag
          def initialize(role, word)
            @role = role
            @word = word
          end

          def read(reading)
            on = state(reading)
            reading.give(name)
            reading.switch(name, on)
            []
          end

          private def name
            "--#{@role.flag.name}"
          end

          private def state(reading)
            # usage-lib reads the word of a flag that takes no value, with any
            # text after an =, as the flag alone, and a switch's as on.
            negated = @role.negated
            return !negated unless @word.equals?
            raise(Mistake, Complaint.needless(@role.spelling)) if negated || !reading.switch?(name)

            switched
          end

          private def switched
            case @word.value
            when "true" then true
            when "false" then false
            else raise(Mistake, Complaint.true_or_false(@role.spelling, @word.shown_value))
            end
          end
        end
      end
    end
  end
end
