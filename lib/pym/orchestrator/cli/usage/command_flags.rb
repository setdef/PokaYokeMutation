# frozen_string_literal: true

require "ferro/usage_lib"
require_relative("command_path")
require_relative("flag_table")
require_relative("flags")
require_relative("help_page")
require_relative("line")
require_relative("reading")
require_relative("typed_line")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class CommandFlags
          SPEC = Ferro::UsageLib::Spec.parse_file(
            File.expand_path("../../../../../pym.usage.kdl", File.dirname(__FILE__))
          )
          HELP = "help"
          private_constant(:SPEC, :HELP)

          def self.verify
            new("verify", [Flags.config_file, *Flags::VERIFY], [Flags::NO_COLOR])
          end

          def self.overview
            HelpPage.new(SPEC, []).to_s
          end

          def self.init
            new("init", Flags::INIT, [Flags::NO_INPUT])
          end

          def self.serve
            new("serve", Flags::SERVE, [])
          end

          attr_reader :command

          def initialize(command, flags, plain, spec: SPEC)
            @command = command
            @spec = spec
            help = spec_command.flags.find { |flag| flag.name == HELP }
            @table = FlagTable.new(flags, plain, _ = help)
            @reading = Reading.new(@table)
          end

          def options
            @reading.options
          end

          def parse(words, typed_command = @command)
            @reading = Reading.new(@table)
            line = TypedLine.new(@command, words, typed_command)
            Line.new(@spec, @table).words(line).flat_map { |word| word.read(@reading) }
          end

          def given?(plain_flag)
            @reading.given?(plain_flag)
          end

          def help?(words)
            words.any? { |word| @table.asks_for_help?(word) }
          end

          def page(words)
            HelpPage.new(@spec, CommandPath.new(@spec, TypedLine.new(@command, words)).commands).to_s
          end

          private def spec_command
            _ = @spec.cmd.subcommands[@command]
          end

          # @dynamic command
        end
      end
    end
  end
end
