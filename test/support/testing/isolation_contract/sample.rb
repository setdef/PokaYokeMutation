# frozen_string_literal: true

require_relative "sample_project"
require_relative "session"

module PokaYokeMutation
  module Testing
    module IsolationContract
      # What the contract's tests share: a sample project in a new folder for each
      # test, and the runs of its tests through the adapter.
      module Sample
        private def with_sample(&)
          SampleProject.open(static: runs_static_red_rabbits?, &)
        end

        private def isolated(sample, *batches, concurrency: 1, pulse: SharedKernel::Generic::Processes::Pulse.silent)
          Session.new(self, sample, concurrency, pulse).results(*batches)
        end

        private def isolated_one(red_rabbit_id, *names, timeout_ms: SampleProject::TIME_LIMIT_MS)
          with_sample { |sample| isolated(sample, [sample.run(red_rabbit_id, *names, timeout_ms:)])[red_rabbit_id] }
        end
      end
    end
  end
end
