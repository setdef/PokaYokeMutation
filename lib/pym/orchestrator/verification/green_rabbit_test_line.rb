# frozen_string_literal: true

require_relative "../plan/time_limit"
require_relative "../wording/elapsed"
require_relative "../wording/quantity"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class GreenRabbitTestLine
        def initialize(result)
          @result = result
          @results = result.results
        end

        def to_s
          count = Wording::Quantity.new(@results.size, "poka-yoke")
          "In the green rabbit test, #{count} accepted your unchanged code in " \
            "#{Wording::Elapsed.new(@result.duration_ms)}: #{times}."
        end

        private def times
          inside, outside = @results.one? ? ["the poka-yoke", "it"] : ["the poka-yokes", "them"]
          "#{Plan::TimeLimit.total(@results).round} ms inside #{inside} and " \
            "#{Plan::TimeLimit.overhead(@result).round} ms outside #{outside}, " \
            "which pym adds to each red rabbit's time limit"
        end
      end
    end
  end
end
