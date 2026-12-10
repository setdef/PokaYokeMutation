# frozen_string_literal: true

require_relative "schedule"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Isolations < Data.define(:runtime, :static)
        def open(config)
          runtime.start(config)
          static.start(config)
          yield
        ensure
          stop
        end

        def green_rabbit_test(config)
          runtime.green_rabbit_test(config)
        end

        def run_all(runs, slowdown, &)
          statics, runtimes = runs.partition(&:static)
          Schedule.new(runtime, slowdown).run_all(runtimes, &)
          Schedule.new(static, slowdown).run_all(statics, &)
        end

        private def stop
          runtime.stop
        ensure
          static.stop
        end

        # @dynamic runtime, static
      end
    end
  end
end
