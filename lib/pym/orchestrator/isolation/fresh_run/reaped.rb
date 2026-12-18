# frozen_string_literal: true

require_relative "stage"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshRun
        class Reaped < Stage
          def initialize(folder, ending, rested = nil)
            super()
            @folder = folder
            @ending = ending
            @rested = rested
          end

          def land(landing)
            landing.call(@folder.messages, @ending)
            # The caller holds the worker from here on.
            rested = @rested
            @rested = nil
            rested
          ensure
            @folder.remove
          end

          def stop
            @rested&.stop
          ensure
            @folder.remove
          end
        end
      end
    end
  end
end
