# frozen_string_literal: true

require_relative "map"

module PokaYokeMutation
  module Orchestrator
    class Plan
      class StaticIgnoringMap < Map
        def static?(_id)
          false
        end

        def ignored?(id)
          hit_while_loading?(id) && covering(id).empty?
        end
      end
    end
  end
end
