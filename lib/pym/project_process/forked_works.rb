# frozen_string_literal: true

require_relative "forked_green_rabbit_test"
require_relative "runtime/green_rabbit_test_poka_yokes"
require_relative "runtime_red_rabbit_test"

module PokaYokeMutation
  module ProjectProcess
    class ForkedWorks
      def initialize(runner, poka_yokes, folder)
        @runner = runner
        @poka_yoke_ids = poka_yokes.map(&:id)
        @folder = folder
      end

      def green_rabbit_test
        # In the green rabbit test, the child runs every poka-yoke that the
        # parent loaded.
        ForkedGreenRabbitTest.new(Runtime::GreenRabbitTestPokaYokes.new(@runner, @poka_yoke_ids), @folder)
      end

      def run(run)
        RuntimeRedRabbitTest.new(@runner, run)
      end
    end
  end
end
