# frozen_string_literal: true

require_relative "failures/raised"
require_relative "metrics"
require_relative "scope"
require_relative "verification/broadcast"
require_relative "verification/ending"
require_relative "verification/isolations"
require_relative "verification/outcome"
require_relative "verification/trial"

module PokaYokeMutation
  module Orchestrator
    class Verification
      def initialize(isolations, reporters, preparing:, log:, pulse_seconds: Broadcast::PULSE_SECONDS)
        @log = log
        @isolations = isolations
        @preparing = preparing
        @broadcast = Broadcast.new(reporters, pulse_seconds)
      end

      def call(config, target = Scope::EVERY)
        ending = Ending.new(@broadcast, @log)
        instrumenting = @preparing.instrumenting(config, target)
        results = ending.finishing { run_stages(config, instrumenting).tell(ending) }
        Metrics.count(results.map(&:status)).miss_rate
      end

      def discover(config, target = Scope::EVERY)
        showing { @preparing.instrumenting(config, target).call }
      end

      private def run_stages(config, instrumenting)
        @preparing.notify_older_ruby
        showing do
          instrumented = instrumenting.call
          @isolations.open(instrumented.sources, @broadcast.pulse) do |runtime, static|
            trying(config, Isolations.new(runtime:, static:), instrumented)
          end
        end
      end

      private def showing
        yield
      ensure
        # A failed stage leaves its status shown. When hiding it raises, as on a terminal that can
        # no longer be written to, the stage's error is still the one raised.
        Failures::Raised.by { @log.hide_status }
      end

      private def trial(config)
        Trial.new(config, @broadcast, @log, @preparing.incremental(config), advice: @preparing.advice)
      end

      private def trying(config, isolations, instrumented)
        isolations.open(config) { trial(config).call(isolations, instrumented) }
      end
    end
  end
end
