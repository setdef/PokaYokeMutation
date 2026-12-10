# frozen_string_literal: true

require "json"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class Body
          TYPES = {
            full: :to_h.to_proc,
            mutationScore: -> (report) { { mutationScore: report.mutation_score } },
          }.freeze
          private_constant(:TYPES)

          def initialize(settings)
            @name = settings.dashboard_report_type.to_sym
            @type = TYPES[@name]
          end

          def full?
            @name == :full
          end

          def call(report)
            JSON.generate(@type.call(report))
          end
        end
      end
    end
  end
end
