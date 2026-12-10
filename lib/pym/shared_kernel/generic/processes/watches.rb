# frozen_string_literal: true

require_relative "../cleanup_steps"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class Watches
          include Enumerable

          def initialize(io = IO)
            @io = io
            @watches = []
          end

          def add(watch)
            @watches << watch
            nil
          end

          def each(&)
            @watches.each(&)
          end

          def size
            @watches.size
          end

          def empty?
            @watches.empty?
          end

          def wait(inputs)
            ready = readable(inputs)
            @watches.each { |watch| watch.take(ready) }
            [ready & inputs, ended]
          end

          def stop
            CleanupSteps.stop_all(@watches)
          end

          private def readable(inputs)
            # One wait for every process's pipe, and for the inputs, until the
            # soonest look that a watch needs. With neither, nothing to wait for.
            looks = @watches.filter_map(&:wake_in)
            return [] if looks.empty? && inputs.empty?

            @io.select([*inputs, *@watches.flat_map(&:outputs)], nil, nil, looks.min)&.first || []
          end

          private def ended
            done = @watches.select(&:done?)
            done.map { |watch| finished(watch) }
          end

          private def finished(watch)
            # A watch leaves the set once it has finished, so that a raise before
            # then, its own or another's, leaves it where stop ends it.
            result = watch.finish
            @watches.delete(watch)
            result
          end
        end
      end
    end
  end
end
