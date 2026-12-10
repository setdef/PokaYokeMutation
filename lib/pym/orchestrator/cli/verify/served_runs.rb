# frozen_string_literal: true

require_relative("../terminal/color")
require_relative("../terminal/console")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class ServedRuns
          QUIET = Terminal::Color.new(true)
          private_constant(:QUIET)

          def initialize(assembly, stderr)
            @assembly = assembly
            @stderr = stderr
          end

          def discover(config, target)
            log = started(config)
            @assembly.pipeline([], log, Cleanup::TemporaryFolders.new).discover(checked(config, log), target)
          end

          def verify(config, target, reporters)
            log = started(config)
            @assembly.pipeline(reporters, log, Cleanup::TemporaryFolders.new).call(checked(config, log), target)
          end

          private def started(config)
            @assembly.prepare(config)
            # Every line goes to standard error, so that standard output holds
            # the protocol's messages and nothing else.
            Terminal::Console.new(@stderr).log(config.log_level, QUIET)
          end

          private def checked(config, log)
            Scope::Templates::LeftOut.new(config, @assembly.root).config(log)
          end
        end
      end
    end
  end
end
