# frozen_string_literal: true

require_relative "herb_parse"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class HerbTags
        def initialize(herb)
          @herb = herb
        end

        def call(text)
          HerbParse.nul(text) || parsed(text)
        end

        private def parsed(text)
          # Herb reads the ERB tags alone, as an engine does, so markup split
          # between a partial and its layout leaves the tags readable. With
          # no time limit and no cap on errors, which tags Herb finds doesn't
          # depend on the computer's speed.
          HerbParse.new(@herb.parse(text, html: false, analyze: false, timeout: 0, max_errors: nil)).tags
        end
      end
    end
  end
end
