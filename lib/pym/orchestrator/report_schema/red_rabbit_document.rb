# frozen_string_literal: true

require_relative "discovered_red_rabbit"
require_relative "translation"

module PokaYokeMutation
  module Orchestrator
    module ReportSchema
      class RedRabbitDocument
        def initialize(result, location)
          @result = result
          @location = location
        end

        def to_h
          { **DiscoveredRedRabbit.new(@result.red_rabbit, @location).to_h, **outcome }.reject do |_name, value|
            Array(value).empty?
          end
        end

        private def outcome
          {
            status: Translation.status(@result.status),
            statusReason: @result.status_reason,
            coveredBy: @result.controls,
            killedBy: @result.rejected_by,
            testsCompleted: @result.poka_yokes_completed,
            duration: @result.duration_ms,
            static: @result.static,
          }
        end
      end
    end
  end
end
