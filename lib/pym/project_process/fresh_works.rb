# frozen_string_literal: true

require_relative "../shared_kernel/protocol/run_messages/green_rabbit_test"
require_relative "../shared_kernel/verification/red_rabbit_test"
require_relative "fresh_green_rabbit_test"
require_relative "fresh_red_rabbit_test"

module PokaYokeMutation
  module ProjectProcess
    class FreshWorks < Data.define(:runner)
      def for(line, poka_yokes)
        # The line holds the green rabbit test or a red rabbit test, in the form that the fork
        # parent reads, so this process tells one from the other as the fork parent does.
        found = SharedKernel::Protocol::RunMessages::GreenRabbitTest.from_line(line)
        if found
          FreshGreenRabbitTest.new(runner, found, poka_yokes)
        else
          FreshRedRabbitTest.new(runner, SharedKernel::Verification::RedRabbitTest.from_json(line))
        end
      end

      # @dynamic runner
    end
  end
end
