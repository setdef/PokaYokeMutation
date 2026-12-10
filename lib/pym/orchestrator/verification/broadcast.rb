# frozen_string_literal: true

require_relative("../../shared_kernel/generic/cleanup_steps")
require_relative("../failures/raised")

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Broadcast
        def initialize(reporters)
          @reporters = reporters
        end

        def call(event)
          SharedKernel::Generic::CleanupSteps.every(@reporters) { |reporter| Failures::Raised.by { reporter.call(event) } }
        end
      end
    end
  end
end
