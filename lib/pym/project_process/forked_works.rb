# frozen_string_literal: true

require_relative "forked_green_rabbit_test"
require_relative "runtime/green_rabbit_test_poka_yokes"

module PokaYokeMutation
  module ProjectProcess
    class ForkedWorks < Data.define(:runner, :folder, :holder, :poka_yoke_ids)
      def initialize(runner:, folder:, holder: Runtime::Recording, poka_yoke_ids: [])
        super
      end

      def loaded(poka_yokes)
        with(poka_yoke_ids: poka_yokes.map(&:id))
      end

      def green_rabbit_test
        # In the green rabbit test, the child runs every poka-yoke that the
        # parent loaded.
        ForkedGreenRabbitTest.new(Runtime::GreenRabbitTestPokaYokes.new(runner, poka_yoke_ids), folder, holder)
      end

      # @dynamic runner, folder, holder, poka_yoke_ids
    end
  end
end
