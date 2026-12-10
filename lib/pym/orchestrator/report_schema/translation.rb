# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module ReportSchema
      module Translation
        STATUSES = {
          Rejected: "Killed",
          FalselyAccepted: "Survived",
          NoControls: "NoCoverage",
        }.transform_keys(&:to_s).freeze
        private_constant(:STATUSES)

        def self.status(status)
          STATUSES.fetch(status, status)
        end

        def self.score(miss_rate)
          miss_rate&.then { |rate| rate.detected.fdiv(rate.opportunities) * 100 }
        end

        def self.thresholds(config)
          { high: 100 - config.zone_yellow, low: 100 - config.zone_red }
        end
      end
    end
  end
end
