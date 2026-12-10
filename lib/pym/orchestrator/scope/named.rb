# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Scope
      class Named < Data.define(:place, :location, :construct_name, :replacement)
        def holds?(path, containment)
          containment.inside?(path, place)
        end

        def selects?(spot, containment)
          holds?(spot.path, containment) && spot.key == [location, construct_name, replacement.b]
        end

        # @dynamic place, location, construct_name, replacement
      end
    end
  end
end
