# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/recorded_groups"
require_relative "forked_streams"
require_relative "forked_works"
require_relative "forking"
require_relative "piped_tests"
require_relative "reuse_limit"
require_relative "worker_loop"
require_relative "workers"

module PokaYokeMutation
  module ProjectProcess
    class Reuse < ReuseLimit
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
    end
  end
end
