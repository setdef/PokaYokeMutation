# frozen_string_literal: true

require_relative("../../shared_kernel/generic/cleanup_steps")
require_relative("../../shared_kernel/generic/processes/pulse")
require_relative("../events/pulse_beat")
require_relative("../failures/raised")

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Broadcast
        PULSE_SECONDS = 1
        public_constant(:PULSE_SECONDS)

        def initialize(reporters, pulse_seconds = PULSE_SECONDS)
          @reporters = reporters
          @pulse_seconds = pulse_seconds
        end

        def pulse
          SharedKernel::Generic::Processes::Pulse.new(@pulse_seconds) { call(Events::PulseBeat.new) }
        end

        def call(event)
          SharedKernel::Generic::CleanupSteps.every(@reporters) { |reporter| Failures::Raised.by { reporter.call(event) } }
        end
      end
    end
  end
end
