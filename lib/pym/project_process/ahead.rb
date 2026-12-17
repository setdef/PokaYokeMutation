# frozen_string_literal: true

require_relative "../shared_kernel/verification/red_rabbit_test"
require_relative "finisher"
require_relative "loaded_poka_yokes"
require_relative "release_wait"
require_relative "run_report"
require_relative "runtime"
require_relative "runtime_red_rabbit_test"

module PokaYokeMutation
  module ProjectProcess
    class Ahead
      def self.build(runner, details)
        new(runner, details.first.to_s, details[1].to_s)
      end

      def initialize(runner, run_path, results_path)
        @runner = runner
        @run_path = run_path
        @results_path = results_path
      end

      def call(input = $stdin, finisher = Finisher.new, runtime = Runtime)
        release = ReleaseWait.taken(input)
        # Binary, because a text-mode write on Windows turns each LF into
        # CRLF.
        File.open(@results_path, "wb") do |file|
          report = RunReport.new(file)
          finisher.call(report) { serve(release, report, runtime) }
        end
      end

      private def serve(release, report, runtime)
        release.start
        LoadedPokaYokes.of(@runner, report)
        release.await
        run = SharedKernel::Verification::RedRabbitTest.from_json(File.read(@run_path, encoding: Encoding::UTF_8))
        RuntimeRedRabbitTest.new(@runner, run, runtime).call(report)
      end
    end
  end
end
