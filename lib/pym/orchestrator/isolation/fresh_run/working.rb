# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/processes/ending"
require_relative "../../../shared_kernel/generic/processes/timer"
require_relative "reaped"
require_relative "stage"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshRun
        class Working < Stage
          def initialize(folder, worker, timer)
            super()
            @folder = folder
            @worker = worker
            @timer = timer
            @ended = false
          end

          def outputs
            @worker.outputs
          end

          def take(ready)
            @worker.take(ready)
            timer = @timer
            timer.poka_yokes_started if !timer.poka_yokes_started? && @folder.started?
            nil
          end

          def wake_in
            left = @timer.left
            polled? ? [left, SharedKernel::Generic::Processes::Timer::POLL_SECONDS].min : left
          end

          def done?
            ended? || @worker.reaped? || @timer.over?
          end

          def reap
            ending, rested = ended? ? [ended_test, @worker.rest] : [@worker.ended(@timer), nil]
            Reaped.new(@folder, ending.with(errors: @worker.tail), rested)
          end

          def stop
            @worker.stop
          ensure
            @folder.remove
          end

          private def ended?
            # The ring only wakes the orchestrator to look: whether the red rabbit test ended is in
            # its results file, which the worker closed before it rang.
            @ended ||= @worker.rung? && @folder.messages.ended?
          end

          private def ended_test
            SharedKernel::Generic::Processes::Ending.ended_test(duration_ms: @timer.elapsed_ms)
          end

          private def polled?
            # A first poka-yoke's start shows only on a look at the results file, and a process
            # whose pipes ended without its reap can end at any moment after.
            !@timer.poka_yokes_started? || !(@worker.open? || @worker.reaped?)
          end
        end
      end
    end
  end
end
