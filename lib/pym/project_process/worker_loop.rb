# frozen_string_literal: true

require_relative "../shared_kernel/verification/red_rabbit_test"
require_relative "runtime"
require_relative "runtime_red_rabbit_test"

module PokaYokeMutation
  module ProjectProcess
    class WorkerLoop
      def initialize(runner, commands, process = Process, runtime = Runtime)
        @runner = runner
        @commands = commands
        @process = process
        @runtime = runtime
      end

      def call(report)
        while (line = @commands.gets)
          code = report.conclude { test(line).call(report) }
          # A red rabbit test that raised leaves the process in a state that nobody can vouch for,
          # so the process ends with the status that a process of one red rabbit test ends with.
          @process.exit!(code) if code.nonzero?
        end
        # Never through the caller's finisher, which would write that one more red rabbit test
        # ended.
        @process.exit!(0)
      end

      private def test(line)
        RuntimeRedRabbitTest.new(@runner, SharedKernel::Verification::RedRabbitTest.from_json(line), @runtime)
      end
    end
  end
end
