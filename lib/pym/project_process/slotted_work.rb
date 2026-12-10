# frozen_string_literal: true

require_relative "../shared_kernel/protocol/worker_variable"

module PokaYokeMutation
  module ProjectProcess
    class SlottedWork
      def initialize(work, slot, environment = ENV)
        @work = work
        @slot = slot
        @environment = environment
      end

      def call(report)
        # The child's own environment, which the processes that its poka-yokes
        # start inherit. The parent's has no slot, so a value read while the
        # project loaded is the same in every child.
        @environment[SharedKernel::Protocol::WorkerVariable::NAME] = @slot.to_s
        @work.call(report)
      end
    end
  end
end
