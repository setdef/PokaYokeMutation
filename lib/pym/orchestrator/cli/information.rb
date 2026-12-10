# frozen_string_literal: true

require_relative("../../version")
require_relative("unknown_command")

module PokaYokeMutation
  module Orchestrator
    class CLI
      class Information
        COMMANDS = %w[init verify serve help].freeze
        public_constant(:COMMANDS)

        def initialize(streams, flags)
          @streams = streams
          @flags = flags
        end

        def help(topic)
          return unknown(topic) unless [nil, "help"].include?(topic)

          page(@flags.overview)
        end

        def page(text)
          @streams.stdout.puts(text)
          0
        end

        def version
          page(VERSION)
        end

        def unknown(command)
          @streams.stderr.puts(command ? UnknownCommand.new(command, COMMANDS).to_s : @flags.overview)
          2
        end

        def usage_error(command, message)
          @streams.stderr.puts(%(#{message} Run "pym help #{command}" for the flags.))
          2
        end
      end
    end
  end
end
