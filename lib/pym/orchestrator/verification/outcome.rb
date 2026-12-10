# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Verification
      module Outcome
        class Completed
          def initialize(results)
            @results = results
          end

          def tell(listener)
            listener.completed(@results)
            @results
          end
        end

        class WithoutPokaYoke
          def initialize
            @results = []
          end

          def tell(listener)
            listener.without_poka_yoke
            @results
          end
        end

        def self.completed(results)
          Completed.new(results)
        end

        def self.without_poka_yoke
          WithoutPokaYoke.new
        end
      end
    end
  end
end
