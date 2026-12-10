# frozen_string_literal: true

require_relative("../command")
require_relative("../usage/flags")
require_relative("run")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class Command < CLI::Command
          CLEANUP = "ending the verification's processes and deleting its temporary files"
          FILE = Usage::Flags.config_file.option
          public_constant(:CLEANUP)
          private_constant(:FILE)

          def initialize(verification:, information:, signals:, flags:)
            super(flags: flags.verify, information:)
            @verification = verification
            @signals = signals
          end

          private def execute(words)
            flags.parse(words)
            @signals.cleaning_up(CLEANUP)
            options = flags.options
            file = _ = options[FILE]
            @verification.call(options: options.except(FILE), file:, no_color: flags.given?(Usage::Flags::NO_COLOR))
          end
        end
      end
    end
  end
end
