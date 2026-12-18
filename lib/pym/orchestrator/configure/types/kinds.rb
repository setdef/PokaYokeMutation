# frozen_string_literal: true

require "did_you_mean"
require_relative "../value_types"

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Types
        AS_GIVEN = -> (value) { value }
        NO_TYPES = Array(nil).freeze
        public_constant(:AS_GIVEN)
        private_constant(:NO_TYPES)

        class Limits < Data.define(:choices, :range)
          def self.among(choices)
            new(choices:, range: nil)
          end

          def self.within(range)
            new(choices: Array(nil), range:)
          end

          def nearest(value)
            return unless value.is_a?(String)

            DidYouMean::SpellChecker.new(dictionary: choices).correct(value).first
          end

          # @dynamic choices, range
        end

        NO_LIMITS = Limits.new(choices: Array(nil), range: nil)
        public_constant(:NO_LIMITS)

        class Kind < Data.define(:description, :predicate, :conversion, :types, :limits)
          def initialize(description:, predicate:, conversion: AS_GIVEN, types: NO_TYPES, limits: NO_LIMITS)
            super
          end

          def described_for(_origin)
            description
          end

          def list?
            false
          end

          def accepts?(value)
            predicate.call(value)
          end

          def convert(value)
            conversion.call(value)
          end

          # @dynamic description, predicate, conversion, types, limits
        end

        class OrNull < Kind
          NULL = "null"
          private_constant(:NULL)

          def described_for(origin)
            "#{description}, or #{origin.null}"
          end

          def types
            [*super, NULL]
          end
        end

        class Switch < Kind
          def described_for(origin)
            description.gsub(/true|false/) { |word| origin.show(word == "true") }
          end
        end

        class List < Kind
          def list?
            true
          end
        end

        def self.list_of(what, conversion = AS_GIVEN)
          List.new(
            "#{what}, each a string",
            -> (value) { value.is_a?(Array) && value.all?(String) },
            conversion,
            [ValueTypes::STRING].freeze
          )
        end

        def self.number(description, range, conversion = AS_GIVEN)
          Kind.new(
            description,
            -> (value) { value.is_a?(Numeric) && value.finite? && range.cover?(value) && Float(value.to_s).finite? },
            conversion,
            [ValueTypes::NUMBER].freeze
          ).with(limits: Limits.within(range))
        end

        # configure/types.rb defines these.
        # @dynamic self.strings, self.utf8?
      end
    end
  end
end
