# frozen_string_literal: true

require_relative "../shared_kernel/protocol/run_messages/green_rabbit_test"
require_relative "../shared_kernel/protocol/run_messages/retire"
require_relative "../shared_kernel/verification/red_rabbit_test"

module PokaYokeMutation
  module ProjectProcess
    class Orders
      def initialize(commands, children, works)
        @commands = commands
        @children = children
        @works = works
      end

      def serve
        nil while serving?
      end

      private def serving?
        @children.wait(@commands.io).empty? || open?
      end

      private def open?
        @commands.read { |line| start(line) } != :closed
      end

      private def start(line)
        green_rabbit_test = SharedKernel::Protocol::RunMessages::GreenRabbitTest.from_line(line)
        return @children.start(green_rabbit_test, @works.green_rabbit_test) if green_rabbit_test

        return @children.retire if SharedKernel::Protocol::RunMessages::Retire.line?(line)

        @children.give(SharedKernel::Verification::RedRabbitTest.from_json(line))
      end
    end
  end
end
