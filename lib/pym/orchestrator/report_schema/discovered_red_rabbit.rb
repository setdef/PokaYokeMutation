# frozen_string_literal: true

require_relative "span"

module PokaYokeMutation
  module Orchestrator
    module ReportSchema
      class DiscoveredRedRabbit
        def initialize(red_rabbit, location)
          @red_rabbit = red_rabbit
          @location = location
        end

        def to_h
          {
            id: @red_rabbit.id.to_s,
            mutatorName: @red_rabbit.construct_name,
            # Exactly the edit's text, never the red rabbit's line or its
            # one-line text in the switch: the HTML log shows it only in a diff
            # over location's range, where any other text would be code that
            # never ran with the red rabbit in it.
            replacement: @red_rabbit.replacement,
            description: @red_rabbit.description,
            location: Span.new(@location).to_h,
          }.compact
        end
      end
    end
  end
end
