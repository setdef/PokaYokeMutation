# frozen_string_literal: true

require_relative("environment_variables")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class Travis
          def self.running_in?(variables)
            # Each provider reads the environment variables that StrykerJS reads for it, in
            # packages/core/src/reporters/ci/, as the Stryker dashboard documentation lists them.
            variables.filled?("HAS_JOSH_K_SEAL_OF_APPROVAL")
          end

          def initialize(env)
            @env = EnvironmentVariables.new(env)
          end

          def project
            slug = @env.filled("TRAVIS_REPO_SLUG")
            "github.com/#{slug}" if slug
          end

          def version
            @env.filled("TRAVIS_PULL_REQUEST_BRANCH") || @env.filled("TRAVIS_BRANCH")
          end
        end
      end
    end
  end
end
