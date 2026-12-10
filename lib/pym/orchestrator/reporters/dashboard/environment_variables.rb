# frozen_string_literal: true

require_relative("failure")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class EnvironmentVariables
          def initialize(env)
            @env = env
          end

          def required(name)
            @env.fetch(name) { raise(Failure, %(The environment variable "#{name}" is missing.)) }
          end

          def filled(name)
            value = @env.fetch(name, nil)
            value unless value.to_s.empty?
          end

          def filled?(name)
            !@env.fetch(name, nil).to_s.empty?
          end
        end
      end
    end
  end
end
