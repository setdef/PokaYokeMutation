# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/recorded_groups"
require_relative "finisher"
require_relative "group_join"
require_relative "new_groups"
require_relative "run_report"

module PokaYokeMutation
  module ProjectProcess
    class ForkedChild
      def initialize(streams, process = Process, recorded = SharedKernel::Generic::Processes::RecordedGroups.new(nil))
        @streams = streams
        @process = process
        @recorded = recorded
        @finisher = Finisher.new(process)
      end

      def call(start)
        report = RunReport.new(start.writer)
        # Inside the finisher, so that a raise in the setup is the work's
        # error, as one in the work is, and ends the child with exit!. The
        # child's pipe is open from the fork, so the error can be written.
        @finisher.call(report) do
          settle(start)
          start.work.call(report)
        end
      end

      private def settle(start)
        ProjectProcess::GroupJoin.new(@process).call(start.group)
        @streams.call(start.errors)
        NewGroups.new(@recorded).install
      end
    end
  end
end
