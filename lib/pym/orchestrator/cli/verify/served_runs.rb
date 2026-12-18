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
            @assembly.pipeline(config, [], started(config)).discover(config, target)
          end

          def verify(config, target, reporters)
            @assembly.pipeline(config, reporters, started(config)).call(config, target)
          end

          private def started(config)
            @assembly.prepare(config)
            # Every line goes to standard error, so that standard output holds
            # the protocol's messages and nothing else.
            log = Terminal::Console.new(@stderr).log(config.log_level, QUIET)
            Isolation::RunFolders.new(log:, set: Cleanup::TemporaryFolders.new)
          end
        end
      end
    end
  end
end
