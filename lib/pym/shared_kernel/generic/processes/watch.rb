# frozen_string_literal: true

require_relative "child_process"
require_relative "ending"
require_relative "timer"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class Watch
          def initialize(child, pipe, timer, start)
            @child = child
            @pipe = pipe
            @timer = timer
            @start = start
          end

          def outputs
            [@pipe.io].compact
          end

          def take(ready)
            # The pipe ends when the process does, unless the process handed it
            # on, or moved it. The system can take a moment more to let an ending
            # process be reaped.
            @pipe.take(ready) { @child.reap(ChildProcess::ENDING_SECONDS) }
            # On every look, without waiting, so a process that ended while one
            # that its poka-yokes started holds the pipe is done at once.
            @child.reap
            first_poka_yoke
          end

          def wake_in
            left = @timer.left
            polled? ? [left, Timer::POLL_SECONDS].min : left
          end

          def done?
            @child.reaped? || @timer.over?
          end

          def finish
            # Timed out only if the process itself still ran at its deadline.
            timed_out = @child.running?
            # What its poka-yokes started dies with it, before the pipe is read to its
            # end, because a forked child's pipe is read for as long as anything
            # still writes to it.
            @child.stop
            # What the process wrote before it ended is in the pipe by now. A
            # process that its poka-yokes started can hold the pipe open, so this
            # takes what is there and waits for no more.
            @pipe.finish
            Ending.of(@child.status, timed_out:, duration_ms: @timer.elapsed_ms)
          end

          def stop
            @child.stop
          ensure
            @pipe.close
          end

          private def first_poka_yoke
            timer = @timer
            timer.poka_yokes_started if !timer.poka_yokes_started? && @start.started?
            nil
          end

          private def polled?
            # A first poka-yoke whose start shows only on a look needs one, and a
            # process whose pipe ended without it can end at any moment after.
            (@start.polled? && !@timer.poka_yokes_started?) || !(outputs.any? || @child.reaped?)
          end
        end
      end
    end
  end
end
