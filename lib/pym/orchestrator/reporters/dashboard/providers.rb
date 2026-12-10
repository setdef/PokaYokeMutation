# frozen_string_literal: true

require_relative("circle_ci")
require_relative("environment_variables")
require_relative("github_actions")
require_relative("no_provider")
require_relative("travis")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        module Providers
          ALL = [Travis, CircleCI, GitHubActions].freeze
          private_constant(:ALL)

          def self.detect(env)
            variables = EnvironmentVariables.new(env)
            (ALL.find { |provider| provider.running_in?(variables) } || NoProvider).new(env)
          end
        end
      end
    end
  end
end
