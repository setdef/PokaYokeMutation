# frozen_string_literal: true

require_relative "../language_constructs/error_simulator/walk"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class Making < Data.define(:simulated_errors, :policy)
        def made(parsed, first_id)
          LanguageConstructs::ErrorSimulator::Walk.new(parsed, simulated_errors:, first_id:, policy:).made
        end

        def log
          policy.log
        end

        # @dynamic simulated_errors, policy
      end
    end
  end
end
