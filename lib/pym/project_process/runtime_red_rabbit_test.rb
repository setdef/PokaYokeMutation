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
        @runtime.activate_red_rabbit(@run.red_rabbit.id)
        @runner.run(@run.poka_yoke_ids, bail: true, observer: report)
      end
    end
  end
end
