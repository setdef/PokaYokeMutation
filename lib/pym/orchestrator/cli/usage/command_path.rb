# frozen_string_literal: true

require "ferro/usage_lib"

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class CommandPath
          PROGRAM = "pym"
          COMMAND = Ferro::UsageLib::Parse::TokenRole::Command
          private_constant(:PROGRAM, :COMMAND)

          def initialize(spec, line)
            @spec = spec
            @command = line.command
            @texts = line.texts
          end

          def commands
            command = @spec.cmd
            names.map { |name| command = _ = command.subcommands[name] }
          end

          private def names
            tokens = Ferro::UsageLib::Parser.new(@spec).explain([PROGRAM, @command, *@texts]).tokens
            tokens.flat_map(&:roles).filter_map { |role| role.name if role.is_a?(COMMAND) }
          rescue Ferro::UsageLib::Miette::Error
            # Words that usage-lib refuses still ask for the page of their command.
            [@command]
          end
        end
      end
    end
  end
end
