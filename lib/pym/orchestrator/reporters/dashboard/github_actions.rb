# frozen_string_literal: true

require_relative("environment_variables")
require_relative("git_reference")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class GitHubActions
          def self.running_in?(variables)
            # Each provider reads the environment variables that StrykerJS reads for it, in
            # packages/core/src/reporters/ci/, as the Stryker dashboard documentation lists them.
            variables.filled?("GITHUB_ACTION")
          end

          def initialize(env)
            @env = EnvironmentVariables.new(env)
          end

          def project
            "github.com/#{@env.required('GITHUB_REPOSITORY')}"
          end

          def version
            GitReference.new(@env.required("GITHUB_REF")).version
          end
        end
      end
    end
  end
end
