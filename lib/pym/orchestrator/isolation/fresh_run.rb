# frozen_string_literal: true

require_relative "../process_control/deferred"
require_relative "../verdict"
require_relative "fresh_run/made"
require_relative "fresh_run/stage"
require_relative "slotted_run"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshRun
        def self.judged(run, folder, slot)
          new(run, folder, slot) { |messages, ending| yield(Verdict.new(run, messages, ending).result) }
        end

        def initialize(run, folder, slot, &landing)
          @slotted = SlottedRun.new(run:, slot:)
          @landing = landing
          @stage = Made.new(folder)
        end

        def run
          @slotted.run
        end

        def slot
          @slotted.slot
        end

        def launch(launch, recipe)
          hand_over { @stage.spawn(launch, @slotted, recipe) }
        end

        def outputs
          @stage.outputs
        end

        def take(ready)
          @stage.take(ready)
        end

        def wake_in
          @stage.wake_in
        end

        def done?
          @stage.done?
        end

        def ahead?
          @stage.ahead?
        end

        def release
          hand_over { @stage.release(run) }
        end

        def finish
          # Reaped before it lands, so that a stop during the landing leaves the process alone,
          # because its ID may name another process by then.
          @stage = @stage.reap
          @stage.land(@landing)
        end

        def stop
          @stage.stop
          @stage = Stage.new
          nil
        end

        private def hand_over
          # The fresh run holds what the step made before signals are allowed again, so a signal that
          # arrives during the step raises only once stop can end it.
          ProcessControl::Deferred.signals { @stage = yield }
          nil
        end
      end
    end
  end
end
