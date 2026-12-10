# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Scope
      class Spot < Data.define(:path, :location, :red_rabbit)
        def key
          [location, red_rabbit.construct_name, red_rabbit.replacement.b]
        end

        # @dynamic path, location, red_rabbit
      end
    end
  end
end
