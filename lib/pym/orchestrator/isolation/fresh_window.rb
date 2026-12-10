# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/run_messages/slot"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshWindow
        def initialize(watches, size, ahead)
          @watches = watches
          @size = size
          @ahead = ahead
        end

        def room?
          @watches.size < @size + @ahead
        end

        def slot
          SharedKernel::Protocol::RunMessages::Slot.lowest_free(@watches.map(&:slot))
        end

        def release
          # The oldest first, so that the runs run in the order they started.
          waiting = @watches.select(&:ahead?)
          waiting.first(@size - (@watches.size - waiting.size)).each(&:release)
        end
      end
    end
  end
end
