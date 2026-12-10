# frozen_string_literal: true

require_relative "stage"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshRun
        class Reaped < Stage
          def initialize(folder, ending)
            super()
            @folder = folder
            @ending = ending
          end

          def land(landing)
            landing.call(@folder.messages, @ending)
            nil
          ensure
            @folder.remove
          end

          def stop
            @folder.remove
          end
        end
      end
    end
  end
end
