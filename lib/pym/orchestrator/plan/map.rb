# frozen_string_literal: true

require_relative "error"

module PokaYokeMutation
  module Orchestrator
    class Plan
      class Map
        NO_RESULT = "In the green rabbit test, pym recorded the red rabbits whose code %<poka_yokes>s ran, but " \
          "has no result for those poka-yokes, so it can't tell whether they accepted your unchanged code. " \
          "The test runner adapter has a fault: it reported their start without their result."
        private_constant(:NO_RESULT)

        def self.check(green_rabbit_test)
          unknown = green_rabbit_test.buckets.keys - green_rabbit_test.results.map { |result| result.poka_yoke.id }
          raise(Error, format(NO_RESULT, poka_yokes: unknown.map(&:inspect).join(" and "))) unless unknown.empty?

          nil
        end

        def self.covering(passed, buckets)
          # A skipped poka-yoke didn't accept the unchanged code, so it can't
          # reject a red rabbit, and isn't a control of any.
          pairs = passed.flat_map { |result| buckets.fetch(result.poka_yoke.id, []).product([result]) }
          pairs.group_by(&:first).transform_values { |pairs_of_red_rabbit| pairs_of_red_rabbit.map(&:last) }
        end

        def initialize(green_rabbit_test)
          Map.check(green_rabbit_test)
          @passed = green_rabbit_test.results.select { |result| result.status == "passed" }
          @static = green_rabbit_test.static_bucket.to_set
          @covering = Map.covering(@passed, green_rabbit_test.buckets)
        end

        def static?(id)
          @static.include?(id)
        end

        def covering(id)
          @covering.fetch(id, [])
        end

        def poka_yokes(id)
          # A value set while a file loads, or between poka-yokes, can reach any
          # poka-yoke, whichever poka-yokes recorded the hit.
          static?(id) ? @passed : covering(id)
        end
      end
    end
  end
end
