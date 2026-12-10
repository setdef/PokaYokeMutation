# frozen_string_literal: true

require_relative "../../report_schema/span"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class MutationReport
        class PokaYokeEntry
          def initialize(poka_yoke)
            @poka_yoke = poka_yoke
          end

          def to_h
            { id: @poka_yoke.id, name: @poka_yoke.name, location: span }.compact
          end

          private def span
            location = @poka_yoke.location
            ReportSchema::Span.new(location).to_h if location
          end
        end
      end
    end
  end
end
