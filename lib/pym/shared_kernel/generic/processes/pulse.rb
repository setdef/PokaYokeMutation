# frozen_string_literal: true

require_relative "monotonic_clock"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class Pulse
          class Silent < Pulse
            def initialize
              super(0)
            end

            def wake_in
              nil
            end

            def beat_if_due
              nil
            end
          end
          private_constant(:Silent)

          def self.silent
            Silent.new
          end

          def initialize(interval_seconds, clock: -> { MonotonicClock.seconds }, &beat)
            @interval = interval_seconds
            @clock = clock
            @beat = beat
            @due = clock.call + interval_seconds
          end

          def wake_in
            [@due - @clock.call, 0.0].max
          end

          def beat_if_due
            now = @clock.call
            return if now < @due

            # From now, not from the missed time, so a long wait costs one beat.
            @due = now + @interval
            @beat&.call
            nil
          end
        end
      end
    end
  end
end
