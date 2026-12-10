# frozen_string_literal: true

require_relative "loaded_poka_yokes"

module PokaYokeMutation
  module ProjectProcess
    class FreshRedRabbitTest
      attr_reader :run

      def initialize(runner, run)
        @runner = runner
        @run = run
      end

      def call(report)
        LoadedPokaYokes.of(@runner, report)
        @runner.run(@run.poka_yoke_ids, bail: true, observer: report)
      end

      # @dynamic run
    end
  end
end
