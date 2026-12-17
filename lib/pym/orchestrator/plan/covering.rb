# frozen_string_literal: true

require_relative "error"

module PokaYokeMutation
  module Orchestrator
    class Plan
      class Covering
        NO_RESULT = "In the green rabbit test, pym recorded the red rabbits whose code %<poka_yokes>s ran, but " \
          "has no result for those poka-yokes, so it can't tell whether they accepted your unchanged code. " \
          "The test runner adapter has a fault: it reported their start without their result."
        private_constant(:NO_RESULT)

        def self.check(green_rabbit_test)
          unknown = green_rabbit_test.buckets.keys - green_rabbit_test.results.map { |result| result.poka_yoke.id }
          raise(Error, format(NO_RESULT, poka_yokes: unknown.map(&:inspect).join(" and "))) unless unknown.empty?

          nil
        end

        def self.by_red_rabbit(passed, buckets)
          # A skipped poka-yoke didn't accept the unchanged code, so it can't
          # reject a red rabbit, and isn't a control of any.
          pairs = passed.flat_map { |result| buckets.fetch(result.poka_yoke.id, []).product([result]) }
          pairs.group_by(&:first).transform_values { |pairs_of_red_rabbit| pairs_of_red_rabbit.map(&:last) }
        end

        attr_reader :passed

        def initialize(green_rabbit_test)
          Covering.check(green_rabbit_test)
          @passed = green_rabbit_test.results.select { |result| result.status == "passed" }
          @by_red_rabbit = Covering.by_red_rabbit(@passed, green_rabbit_test.buckets)
        end

        def of(id)
          @by_red_rabbit.fetch(id, [])
        end

        # @dynamic passed
      end
    end
  end
end
