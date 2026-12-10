# frozen_string_literal: true

require_relative("cli/commands")
require_relative("cli/information")
require_relative("cli/settings")
require_relative("cli/terminal/exit_status")
require_relative("cli/terminal/output")
require_relative("cli/terminal/signals")
require_relative("cli/terminal/streams")

module PokaYokeMutation
  module Orchestrator
    class CLI
      def self.call(argv, **settings)
        new(**settings).call(argv)
      end

      def initialize(**settings)
        given = Settings.new(**settings)
        @streams = Terminal::Streams.new(Terminal::Output.of(given.stdout), Terminal::Output.of(given.stderr))
        @exit_status = Terminal::ExitStatus.new(@streams.stderr)
        @information = Information.new(@streams, given.flags)
        @commands = Commands.new(given, @streams, @information)
      end

      def call(argv)
        # Standard output buffers what the command wrote, so a reader that closed the pipe shows up
        # as an error at this flush.
        @exit_status.guard { dispatch(*argv).tap { @streams.flush } }
      end

      private def dispatch(command = nil, *rest)
        named = @commands.named(command)
        named ? named.call(rest) : information(command, rest.first)
      end

      private def information(word, topic)
        case word
        when "help" then help(topic)
        when "-h", "--help" then help(nil)
        when "--version" then @information.version
        else @information.unknown(word)
        end
      end

      private def help(topic)
        named = @commands.named(topic)
        named ? named.call(%w[--help]) : @information.help(topic)
      end
    end
  end
end
