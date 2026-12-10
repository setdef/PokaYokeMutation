# frozen_string_literal: true

require_relative "holding"
require_relative "outcome"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class Outcomes
          def initialize(source, heredocs, pool)
            @source = source
            @heredocs = heredocs
            @pool = pool
            @syntax = pool.syntax
          end

          def all(red_rabbits, &)
            held = held_for(red_rabbits, &)
            verdicts = @pool.valid(@source, held.filter_map { |_red_rabbit, holdings| holdings.first&.plain }).each
            held.map { |red_rabbit, holdings| of(red_rabbit, holdings, verdicts) }
          end

          private def held_for(red_rabbits)
            red_rabbits.map { |red_rabbit| [red_rabbit, Holding.all(red_rabbit, yield(red_rabbit), @heredocs)] }
          end

          private def of(red_rabbit, holdings, verdicts)
            first, *outer = holdings
            return Outcome.new(red_rabbit:, node: nil, text: nil, valid: false) unless first

            # Few red rabbits can't take a switch at their first node, the statements of a body, so
            # the plain red rabbit of each node around them is parsed in this process, outside the
            # pool.
            outer.reduce(first.outcome(@source, verdicts.next, @syntax)) do |outcome, holding|
              outcome.or_else { holding.parsed_outcome(@source, @syntax) }
            end
          end
        end
      end
    end
  end
end
