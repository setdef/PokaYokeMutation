# frozen_string_literal: true

require_relative "../shared_kernel/verification/red_rabbit_test"

module PokaYokeMutation
  module ProjectProcess
    class PipedTests
      def initialize(commands)
        @commands = commands
      end

      def next_test(report)
        line = @commands.gets or return
        [SharedKernel::Verification::RedRabbitTest.from_json(line), report]
      end

      def ended
        # The fork parent learns of the end from the `{"ended":true}` line that the report wrote to
        # the pipe that it reads.
        nil
      end
    end
  end
end
