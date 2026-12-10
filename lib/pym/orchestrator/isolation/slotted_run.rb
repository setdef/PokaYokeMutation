# frozen_string_literal: true

require_relative "command"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class SlottedRun < Data.define(:run, :slot)
        def environment(red_rabbit_id = run.red_rabbit_id)
          Command.environment(red_rabbit_id, slot:)
        end

        # @dynamic run, slot
      end
    end
  end
end
