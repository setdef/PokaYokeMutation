# frozen_string_literal: true

require_relative "../shared_kernel/protocol/run_messages/green_rabbit_test"
require_relative "../shared_kernel/verification/red_rabbit_test"
require_relative "fresh_green_rabbit_test"
require_relative "fresh_red_rabbit_test"
require_relative "runtime/recording"

module PokaYokeMutation
  module ProjectProcess
    class FreshWorks < Data.define(:runner, :holder)
      def initialize(runner:, holder: Runtime::Recording)
        super
      end

      def for(line, poka_yokes)
        # The line holds the green rabbit test or a red rabbit test, in the form that the fork
        # parent reads, so this process tells one from the other as the fork parent does.
        found = SharedKernel::Protocol::RunMessages::GreenRabbitTest.from_line(line)
        if found
          FreshGreenRabbitTest.new(runner, found, poka_yokes, holder)
        else
          FreshRedRabbitTest.new(runner, SharedKernel::Verification::RedRabbitTest.from_json(line))
        end
      end

      # @dynamic runner, holder
    end
  end
end
