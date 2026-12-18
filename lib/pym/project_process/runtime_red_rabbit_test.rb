# frozen_string_literal: true

require_relative "runtime"

module PokaYokeMutation
  module ProjectProcess
    class RuntimeRedRabbitTest
      def initialize(runner, run, runtime = Runtime)
        @runner = runner
        @run = run
        @runtime = runtime
      end

      def call(report)
        limit = @run.hit_limit
        activate(limit)
        run_poka_yokes(report)
        past_hit_limit(report, limit) if limit
      end

      private def activate(limit)
        @runtime.activate_red_rabbit(@run.red_rabbit.id)
        @runtime.limit_hits(limit) if limit
      end

      private def past_hit_limit(report, limit)
        hits = @runtime.hits_past(limit)
        report.past_hit_limit(hits, limit) if hits
        nil
      end

      private def run_poka_yokes(report)
        @runner.run(@run.poka_yoke_ids, bail: true, observer: report)
      rescue Runtime::HitCount::Reached
        # The test runner let the error through, as from code outside any poka-yoke, and the hit
        # limit still ends the red rabbit test.
        nil
      end
    end
  end
end
