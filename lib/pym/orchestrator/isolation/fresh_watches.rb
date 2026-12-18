# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/pulse"
require_relative "../../shared_kernel/generic/processes/watches"
require_relative "fresh_window"
require_relative "rested"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshWatches
        def initialize(io = IO, pulse = SharedKernel::Generic::Processes::Pulse.silent)
          @watches = SharedKernel::Generic::Processes::Watches.new(io, pulse)
        end

        def add(watch)
          @watches.add(watch)
        end

        def empty?
          @watches.empty?
        end

        def run(runs, window, ahead = 0, &)
          waiting = runs.dup
          places = FreshWindow.new(@watches, window, ahead)
          until waiting.empty? && empty?
            yield(waiting.shift, places.slot, nil) while places.room? && waiting.any?
            places.release
            Rested.new(finish).take_up(waiting, &)
          end
        end

        def finish
          _, ended = @watches.wait([])
          ended.compact
        end

        def stop
          @watches.stop
        end
      end
    end
  end
end
