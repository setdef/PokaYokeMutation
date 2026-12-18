# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/recorded_groups"
require_relative "forked_streams"
require_relative "forked_works"
require_relative "forking"
require_relative "piped_tests"
require_relative "runtime/counting"
require_relative "runtime/recording"
require_relative "worker_loop"
require_relative "workers"

module PokaYokeMutation
  module ProjectProcess
    class Reuse < Data.define(:limit)
      def self.parse(text)
        new(limit: Integer(text, 10))
      end

      def workers(runner, folder)
        forking = Forking.new(
          ForkedStreams,
          recorded: SharedKernel::Generic::Processes::RecordedGroups.new(File.join(folder, "groups"))
        )
        Workers.new(forking, limit) { |commands| WorkerLoop.new(runner, PipedTests.new(commands)) }
      end

      def works(runner, folder)
        ForkedWorks.new(runner:, folder:, holder:)
      end

      private def holder
        # A worker that runs one red rabbit test ends with it, so only workers that run more need
        # the hit limit, and the green rabbit test's counts that it comes from.
        (limit == 1) ? Runtime::Recording : Runtime::Counting
      end

      # @dynamic limit
    end
  end
end
