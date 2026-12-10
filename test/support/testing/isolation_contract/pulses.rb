# frozen_string_literal: true

require_relative "sample"

module PokaYokeMutation
  module Testing
    module IsolationContract
      # What an adapter does with the pulse that it waits on.
      module Pulses
        include Sample

        # Reads one more second each time it is asked, so a pulse of one second is
        # due whenever the adapter looks at it, and no test waits for time to pass.
        class RunningClock
          def initialize
            @seconds = 0.0
          end

          def call
            @seconds += 1.0
          end
        end

        def test_a_pulse_that_is_due_beats_while_a_run_has_no_result_yet
          beats = 0
          pulse = SharedKernel::Generic::Processes::Pulse.new(1, clock: RunningClock.new) { beats += 1 }
          with_sample { |sample| isolated(sample, [sample.run(SampleProject::HARMLESS, :passes)], pulse:) }

          assert_operator(beats, :>, 0)
        end

        def test_a_pulse_that_is_not_due_never_beats_and_never_ends_the_wait_early
          beats = 0
          pulse = SharedKernel::Generic::Processes::Pulse.new(3_600, clock: -> { 0.0 }) { beats += 1 }
          result = with_sample do |sample|
            isolated(sample, [sample.run(SampleProject::HARMLESS, :passes)], pulse:).values.first
          end

          assert_equal([0, "FalselyAccepted"], [beats, result.status])
        end
      end
    end
  end
end
