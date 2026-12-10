# frozen_string_literal: true

require_relative("../command")
require_relative("../usage/flags")
require_relative("run")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Init
        class Command < CLI::Command
          def initialize(init:, information:, flags:)
            super(flags: flags.init, information:)
            @init = init
          end

          private def execute(words)
            flags.parse(words)
            options = flags.options
            flags.given?(Usage::Flags::NO_INPUT) ? @init.without_questions(options:) : @init.call(options:)
          end
        end
      end
    end
  end
end
