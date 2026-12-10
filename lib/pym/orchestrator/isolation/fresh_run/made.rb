# frozen_string_literal: true

require_relative "stage"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshRun
        class Made < Stage
          def initialize(folder)
            super()
            @folder = folder
          end

          def spawn(launch, slotted, recipe)
            launch.call(@folder, slotted, recipe)
          end

          def stop
            @folder.remove
          end
        end
      end
    end
  end
end
