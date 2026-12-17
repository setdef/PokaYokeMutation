# frozen_string_literal: true

require_relative("../project")

module PokaYokeMutation
  module SharedKernel
    module Verification
      class Project
        module SearchPath
          VARIABLE = "PYM_PROJECT_SEARCH_PATH"
          COMMANDS = "PATH"
          public_constant(:VARIABLE)
          private_constant(:COMMANDS)

          def self.running(env = ENV)
            { VARIABLE => env[COMMANDS] }
          end

          def self.of(env)
            value = env[VARIABLE]
            value unless value.to_s.empty?
          end

          def self.environment(search_path)
            search_path ? { COMMANDS => search_path } : {}
          end
        end
      end
    end
  end
end
