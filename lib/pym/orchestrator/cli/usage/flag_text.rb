# frozen_string_literal: true

require_relative("../../configure/origin")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        module FlagText
          NUMBER = /\A-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\z/
          WHOLE = /\A-?\d+\z/
          OUTSIDE_BRACES = /,(?![^{]*\})/
          private_constant(:NUMBER, :WHOLE, :OUTSIDE_BRACES)

          def self.text(word)
            word
          end

          def self.number(word)
            return Integer(word, 10) if WHOLE.match?(word)

            NUMBER.match?(word) ? Float(word) : word
          end

          def self.number_or_none(word)
            (word == Configure::Origin::NONE) ? nil : number(word)
          end

          def self.list(word)
            # A glob such as lib/{a,b}/** holds commas, so this splits only outside
            # braces, where StrykerJS splits at every comma.
            word.split(OUTSIDE_BRACES).reject(&:empty?)
          end
        end
      end
    end
  end
end
