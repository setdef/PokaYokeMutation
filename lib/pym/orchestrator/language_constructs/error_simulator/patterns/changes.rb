# frozen_string_literal: true

require "English"
require "regexp_parser"
require_relative "anchor"
require_relative "character_class"
require_relative "lookaround"
require_relative "property"
require_relative "quantifier"
require_relative "shorthand"
require_relative "unreadable"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Patterns
          module Changes
            KINDS = [Anchor, CharacterClass, Shorthand, Property, Lookaround, Quantifier].freeze
            private_constant(:KINDS)

            UNREADABLE = "pym can't read this regular expression, so it doesn't make red rabbits from it: %<reason>s."
            private_constant(:UNREADABLE)

            def self.of(pattern, options)
              tree = Regexp::Parser.parse(pattern, options:)
              tree.each_expression.flat_map { |expression, _index| at(expression) }
            rescue Regexp::Parser::Error
              raise(Unreadable, format(UNREADABLE, reason: String($ERROR_INFO).inspect))
            end

            def self.at(expression)
              KINDS.flat_map { |kind| kind.of(expression) }
            end
            private_class_method(:at)
          end
        end
      end
    end
  end
end
