# frozen_string_literal: true

require_relative "../../instrumenter"
require_relative "../result"
require_relative "../splice"
require_relative "outcome"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Template
          class Splicing
            def initialize(source, pool)
              @text = source.text
              @ruby = source.instrumenter(pool)
            end

            def instrument(red_rabbits)
              outcomes = @ruby.outcomes(red_rabbits).map { |outcome| Outcome.new(outcome:) }
              sites = outcomes.filter_map(&:site)
              @ruby.spliced(sites)
              Result.new(source: spliced(sites), skipped: outcomes.filter_map(&:skip))
            end

            private def spliced(sites)
              Splice.new(@text, sites).output.force_encoding(@text.encoding)
            end
          end
        end
      end
    end
  end
end
