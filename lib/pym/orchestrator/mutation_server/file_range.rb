# frozen_string_literal: true

require_relative "../scope"
require_relative "fault"
require_relative "span"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class FileRange
        SHAPE = 'The "files" of a request are a list of objects, each with a "path" string and maybe a "range".'
        private_constant(:SHAPE)

        def initialize(json)
          @json = json.is_a?(Hash) ? json : Hash(nil)
        end

        def area(places)
          path = @json[:path]
          raise(Fault.invalid_params(SHAPE)) unless path.is_a?(String)

          Scope::Area.new(place: places.of(path), range:)
        end

        private def range
          range = @json[:range]
          range ? Span.location(range) : Scope::ANYWHERE
        end
      end
    end
  end
end
