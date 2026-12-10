# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class Progress
        class StatusCounts
          def initialize
            @by_status = Hash.new(0)
          end

          def add(status)
            @by_status[status] += 1
          end

          def completed
            @by_status.values.sum
          end

          def falsely_accepted
            @by_status["FalselyAccepted"]
          end

          def timed_out
            @by_status["Timeout"]
          end
        end
      end
    end
  end
end
