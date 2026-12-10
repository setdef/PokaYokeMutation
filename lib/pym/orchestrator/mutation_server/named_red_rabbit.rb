# frozen_string_literal: true

require_relative "../scope"
require_relative "fault"
require_relative "span"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class NamedRedRabbit
        SHAPE = 'The "mutants" of a request are an object whose keys are paths and whose values are objects ' \
          'with a list of "mutants", each with a "location", a "mutatorName" string, and a "replacement" string.'
        private_constant(:SHAPE)

        def self.refuse
          raise(Fault.invalid_params(SHAPE))
        end

        def initialize(json)
          @json = json.is_a?(Hash) ? json : Hash(nil)
        end

        def part(place)
          construct_name, replacement = @json.values_at(:mutatorName, :replacement)
          NamedRedRabbit.refuse unless construct_name.is_a?(String) && replacement.is_a?(String)

          Scope::Named.new(place:, location: Span.location(@json[:location]), construct_name:, replacement:)
        end
      end
    end
  end
end
