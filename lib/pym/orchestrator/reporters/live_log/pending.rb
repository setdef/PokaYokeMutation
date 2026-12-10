# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module LiveLog
        class Pending < Data.define(:red_rabbit, :static, :controls)
          NONE = Array(nil).freeze
          private_constant(:NONE)

          def self.of(run)
            new(red_rabbit: run.red_rabbit, static: run.static, controls: run.controls)
          end

          def self.plan(ready)
            [*ready.unrun, *ready.runs.map { |run| of(run) }].sort_by { |outcome| outcome.red_rabbit.id }
          end

          def status
            "Pending"
          end

          def status_reason
            nil
          end

          def rejected_by
            NONE
          end

          def poka_yokes_completed
            nil
          end

          def duration_ms
            nil
          end

          # @dynamic red_rabbit, static, controls
        end
      end
    end
  end
end
