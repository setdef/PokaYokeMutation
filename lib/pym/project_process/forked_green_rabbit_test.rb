# frozen_string_literal: true

require_relative "runtime"
require_relative "runtime/green_rabbit_test_poka_yokes"

module PokaYokeMutation
  module ProjectProcess
    class ForkedGreenRabbitTest
      def initialize(poka_yokes, folder, holder = Runtime::Recording, runtime = Runtime)
        @poka_yokes = poka_yokes
        @folder = folder
        @holder = holder
        @runtime = runtime
      end

      def call(report)
        # A forked child can't drain its parent's collector, so the child
        # starts one of its own. The static bucket that the parent filled
        # while it loaded stays.
        @runtime.start_green_rabbit_test(@holder.new(collector: Runtime::Collector.new))
        # A process that a poka-yoke forks, as ActiveSupport::Testing::Isolation
        # forks one for each poka-yoke, records its hits too.
        @runtime.record_forks(@folder)
        report.found(@poka_yokes.call(report))
      end
    end
  end
end
