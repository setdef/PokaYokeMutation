# frozen_string_literal: true

require_relative "../error_simulator"
require_relative "occupancy"
require_relative "parsed_file"
require_relative "permits/directives"
require_relative "policy"
require_relative "roster"
require_relative "search"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Walk
          def initialize(parsed, policy:, simulated_errors: ALL, first_id: 1)
            file = parsed.path
            result = parsed.result
            log = policy.log
            names = simulated_errors.map(&:name)
            @search = Search.new(result, file, simulated_errors, log)
            @policy = policy.reading(Permits::Directives.new(file:, result:, names:, log:, comments: parsed.comments))
            @roster = Roster.new(file:, source: result.source.source, first_id:)
          end

          def red_rabbits
            made.red_rabbits
          end

          def ignored
            made.ignored
          end

          def made
            @made ||= @roster.made(chosen(judged(@search.candidates)))
          end

          private def judged(candidates)
            candidates.map { |candidate| candidate.ignored_because(@policy.reason(candidate)) }
          end

          private def chosen(candidates)
            occupancy = Occupancy.new(candidates, @policy)
            candidates.select { |candidate| !@policy.fallback?(candidate) || occupancy.alone?(candidate) }
          end
        end
      end
    end
  end
end
