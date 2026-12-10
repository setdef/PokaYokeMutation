# frozen_string_literal: true

require_relative "loaded_poka_yokes"

module PokaYokeMutation
  module ProjectProcess
    class FreshGreenRabbitTest
      attr_reader :run

      def initialize(runner, run, poka_yokes)
        @runner = runner
        @run = run
        @poka_yokes = poka_yokes
      end

      def call(report)
        # The runtime set up the green rabbit test's recording as it loaded, so the hits made while
        # the poka-yokes load land in the static bucket. A forked child starts the recording again;
        # this process doesn't.
        loaded = LoadedPokaYokes.of(@runner, report)
        report.found(@poka_yokes.new(@runner, loaded.map(&:id)).call(report))
      end

      # @dynamic run
    end
  end
end
