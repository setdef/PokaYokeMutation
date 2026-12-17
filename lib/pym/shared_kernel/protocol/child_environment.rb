# frozen_string_literal: true

require_relative("../verification/project/ruby")
require_relative("../verification/project/search_path")
require_relative("dashboard_api_key_variable")
require_relative("worker_variable")

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module ChildEnvironment
        def self.with(overrides = {})
          # Named with no value, which Process.spawn takes as: unset it. This process
          # never changes its own ENV, so the key is still there to inherit. The
          # variables that name the project's Ruby and hand over its PATH are this
          # process's alone, and a slot that this process inherited would be every process's.
          {
            DashboardApiKeyVariable::NAME => nil,
            WorkerVariable::NAME => nil,
            Verification::Project::Ruby::PATH_VARIABLE => nil,
            Verification::Project::Ruby::VERSION_VARIABLE => nil,
            Verification::Project::SearchPath::VARIABLE => nil,
          }.merge(overrides)
        end
      end
    end
  end
end
