# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/processes/monotonic_clock"
require_relative "../../../shared_kernel/verification/poka_yoke_result"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class RSpecRunner
        class Listener
          STATUSES = { passed: "passed", failed: "failed" }.freeze
          NOT_FINISHED = "RSpec didn't finish the example %<id>p, so it has no result."
          private_constant(:NOT_FINISHED, :STATUSES)

          def self.message(exception)
            exception && "#{exception.class}: #{exception.message}"
          end

          def initialize(poka_yoke, observer)
            @poka_yoke = poka_yoke
            @observer = observer
            @started = SharedKernel::Generic::Processes::MonotonicClock.milliseconds
            @result = nil
          end

          def reporter
            reporter = ::RSpec::Core::Reporter.new(::RSpec.configuration)
            reporter.register_listener(self, :example_started, :example_finished)
            reporter
          end

          def example_started(_notification)
            @started = SharedKernel::Generic::Processes::MonotonicClock.milliseconds
            @observer.poka_yoke_started(@poka_yoke)
          end

          def example_finished(notification)
            result = result_of(notification.example.execution_result)
            @result = result
            @observer.poka_yoke_finished(result)
          end

          def result
            # RSpec finishes every example it is given, so a run with no result
            # is the adapter's fault.
            @result || raise(format(NOT_FINISHED, id: @poka_yoke.id))
          end

          private def result_of(outcome)
            # RSpec's third status, pending, is a skip.
            SharedKernel::Verification::PokaYokeResult.new(
              poka_yoke: @poka_yoke,
              status: STATUSES[outcome.status] || "skipped",
              failure_message: Listener.message(outcome.exception),
              duration_ms: SharedKernel::Generic::Processes::MonotonicClock.milliseconds - @started
            )
          end
        end
      end
    end
  end
end
