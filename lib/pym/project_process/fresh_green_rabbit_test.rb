# frozen_string_literal: true

require_relative "loaded_poka_yokes"
require_relative "runtime"

module PokaYokeMutation
  module ProjectProcess
    class FreshGreenRabbitTest
      attr_reader :run

      def initialize(runner, run, poka_yokes, holder = Runtime::Recording)
        @runner = runner
        @run = run
        @poka_yokes = poka_yokes
        @holder = holder
      end

      def call(report, runtime = Runtime)
        # The runtime set up the green rabbit test's recording as it loaded, so the hits made while
        # the poka-yokes load land in the static bucket. A forked child starts the recording again;
        # this process doesn't.
        loaded = LoadedPokaYokes.of(@runner, report)
        # From here on, as in a child of the fork parent, which loaded the poka-yokes before the
        # fork, so a hit limit is the same on every system.
        runtime.record_with(@holder)
        report.found(@poka_yokes.new(@runner, loaded.map(&:id)).call(report))
      end

      # @dynamic run
    end
  end
end
