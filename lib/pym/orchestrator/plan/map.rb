# frozen_string_literal: true

require_relative "covering"

module PokaYokeMutation
  module Orchestrator
    class Plan
      class Map
        def initialize(green_rabbit_test)
          @covering = Covering.new(green_rabbit_test)
          @static = green_rabbit_test.static_bucket.to_set
        end

        def static?(id)
          hit_while_loading?(id)
        end

        def ignored?(_id)
          false
        end

        def covering(id)
          @covering.of(id)
        end

        def poka_yokes(id)
          # A value set while a file loads, or between poka-yokes, can reach any
          # poka-yoke, whichever poka-yokes recorded the hit.
          static?(id) ? @covering.passed : covering(id)
        end

        protected def hit_while_loading?(id)
          @static.include?(id)
        end
      end
    end
  end
end
