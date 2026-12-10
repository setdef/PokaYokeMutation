# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class HelpSection < Data.define(:heading, :rows)
          ENVIRONMENT = "Environment variables:"
          EXITS = "Exit statuses:"
          private_constant(:ENVIRONMENT, :EXITS)

          def self.environment(envs)
            new(ENVIRONMENT, envs.map { |env| "#{env.name}: #{env.help}" })
          end

          def self.exits(exit_codes)
            new(EXITS, exit_codes.sort_by(&:code).map { |exit_code| "#{exit_code.code}: #{exit_code.help}" })
          end

          def empty?
            rows.empty?
          end

          def to_s
            [heading, *rows.map { |row| "  - #{row}" }].join("\n")
          end

          # @dynamic heading, rows
        end
      end
    end
  end
end
