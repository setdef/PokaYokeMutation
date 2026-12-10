# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Scope
      class Area < Data.define(:place, :range)
        def holds?(path, containment)
          containment.inside?(path, place)
        end

        def selects?(spot, containment)
          holds?(spot.path, containment) && range.contains?(spot.location)
        end

        # @dynamic place, range
      end
    end
  end
end
