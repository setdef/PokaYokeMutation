# frozen_string_literal: true

require_relative("../command")
require_relative("../mistake")
require_relative("../usage/flags")
require_relative("run")
require_relative("words")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class Command < CLI::Command
          WORDS = "pym serve doesn't take words after --. The client names the configuration file, as the " \
            "configFilePath of its configure request."
          CLEANUP = "ending the verification of a request, if one is going, and deleting its temporary files"
          FILE = Usage::Flags.config_file.option
          private_constant(:WORDS, :CLEANUP, :FILE)

          def initialize(serve:, channels:, information:, signals:, flags:)
            super(flags: flags.serve, information:)
            @serve = serve
            @channels = channels
            @verify = flags.verify
            @signals = signals
          end

          private def execute(words)
            line = Words.new(words)
            served(line.verify, @channels.named(flags.parse(line.channel), flags.options))
          end

          private def served(words, channel)
            @verify.parse(words, flags.command)
            options = @verify.options
            return usage_error(WORDS) if options.key?(FILE)

            @signals.cleaning_up(CLEANUP)
            @serve.call(channel, options:)
          end
        end
      end
    end
  end
end
