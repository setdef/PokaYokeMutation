# frozen_string_literal: true

require_relative("../../../shared_kernel/protocol/dashboard_api_key_variable")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class ApiKey
          HEADER = "X-Api-Key"
          VISIBLE = /\A[\x20-\x7e]+\z/
          HIDDEN = "[the dashboard API key]"
          UNUSABLE = "The #{SharedKernel::Protocol::DashboardApiKeyVariable::NAME} environment variable " \
            "has no API key, " \
            "or the key holds a control character, such as a line break, or a character outside ASCII.".freeze
          public_constant(:HEADER, :UNUSABLE)
          private_constant(:VISIBLE, :HIDDEN)

          def self.read(env)
            # Every Stryker reads the key from this variable, as stryker-mutator.github.io says in
            # docs/General/dashboard.md.
            new(env[SharedKernel::Protocol::DashboardApiKeyVariable::NAME])
          end

          def initialize(text)
            @text = text.to_s
          end

          def usable?
            VISIBLE.match?(@text)
          end

          def sign(request)
            request[HEADER] = @text
            request
          end

          def to_s
            HIDDEN
          end

          def inspect
            "#<#{self.class.name} #{HIDDEN}>"
          end
        end
      end
    end
  end
end
