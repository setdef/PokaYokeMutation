# frozen_string_literal: true

require_relative("environment_variables")
require_relative("repository_url")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class CircleCI
          def self.running_in?(variables)
            # Each provider reads the environment variables that StrykerJS reads for it, in
            # packages/core/src/reporters/ci/, as the Stryker dashboard documentation lists them.
            variables.filled?("CIRCLECI")
          end

          def initialize(env)
            @env = EnvironmentVariables.new(env)
          end

          def project
            names = [@env.required("CIRCLE_PROJECT_USERNAME"), @env.required("CIRCLE_PROJECT_REPONAME")]
            [RepositoryUrl.new(@env.required("CIRCLE_REPOSITORY_URL")).host, *names].join("/")
          end

          def version
            %w[CIRCLE_PR_NUMBER CIRCLE_BRANCH CIRCLE_TAG].each do |name|
              value = @env.filled(name)
              return value if value
            end
            nil
          end
        end
      end
    end
  end
end
