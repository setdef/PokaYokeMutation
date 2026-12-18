# frozen_string_literal: true

require "json"
require_relative "../shared_kernel/verification/red_rabbit_test"
require_relative "doorbell"
require_relative "release_wait"
require_relative "run_report"

module PokaYokeMutation
  module ProjectProcess
    class ReleasedTests
      def self.taken(input, output, run_path)
        new(ReleaseWait.taken(input), Doorbell.taken(output), run_path)
      end

      def self.read(path)
        SharedKernel::Verification::RedRabbitTest.from_json(File.read(path, encoding: Encoding::UTF_8))
      end

      def initialize(release, doorbell, run_path)
        @release = release
        @doorbell = doorbell
        @first = run_path
        @file = nil
      end

      def start
        @release.start
      end

      def opened(results_path)
        # Binary, because a text-mode write on Windows turns each LF into CRLF.
        RunReport.new(@file = File.open(results_path, "wb"))
      end

      def next_test(report)
        first = @first or return later
        @first = nil
        # The first line releases the red rabbit test that the command line named.
        @release.await
        [ReleasedTests.read(first), report]
      end

      def ended
        # Closed before the ring, because Windows can't delete a file that a handle still holds
        # open, and the orchestrator deletes the red rabbit test's folder once it has read it.
        close
        @doorbell.ring
      end

      def close
        @file&.close
        @file = nil
      end

      private def later
        line = @release.gets or return
        run_path, results_path = JSON.parse(line)
        [ReleasedTests.read(run_path), opened(results_path)]
      end
    end
  end
end
