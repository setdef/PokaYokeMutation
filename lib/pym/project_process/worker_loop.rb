# frozen_string_literal: true

require_relative "runtime"
require_relative "runtime_red_rabbit_test"

module PokaYokeMutation
  module ProjectProcess
    class WorkerLoop
      def initialize(runner, tests, process = Process, runtime = Runtime)
        @runner = runner
        @tests = tests
        @process = process
        @runtime = runtime
      end

      def call(report)
        while (test = @tests.next_test(report))
          run, written = test
          ran(run, written)
        end
        # Never through the caller's finisher, which would write that one more red rabbit test
        # ended.
        @process.exit!(0)
      end

      private def ran(run, report)
        code = report.conclude { RuntimeRedRabbitTest.new(@runner, run, @runtime).call(report) }
        # A red rabbit test that raised leaves the process in a state that nobody can vouch for,
        # so the process ends with the status that a process of one red rabbit test ends with.
        @process.exit!(code) if code.nonzero?
        @tests.ended
      end
    end
  end
end
