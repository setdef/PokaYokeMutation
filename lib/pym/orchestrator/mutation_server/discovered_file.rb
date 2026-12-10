# frozen_string_literal: true

require_relative "named_red_rabbit"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class DiscoveredFile
        def initialize(json)
          @json = json.is_a?(Hash) ? json : Hash(nil)
        end

        def parts(place)
          listed.map { |red_rabbit| NamedRedRabbit.new(red_rabbit).part(place) }
        end

        private def listed
          listed = @json[:mutants]
          listed.is_a?(Array) ? listed : NamedRedRabbit.refuse
        end
      end
    end
  end
end
